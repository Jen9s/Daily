import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ids.dart';
import '../domain/weather_data.dart';
import '../domain/weather_repository.dart';

/// Port of prototype/js/weather.js (location, Open-Meteo fetch, 30-minute cache).
/// Location via geolocator; falls back to Los Angeles with isFallback=true.
class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository(
    this._db, {
    Dio? dio,
    Future<({double lat, double lon})?> Function()? locate,
  }) : _dio = dio ?? _createDio(),
       _locate = locate ?? _defaultLocate;

  static const String _forecastUrl = 'https://api.open-meteo.com/v1/forecast';
  static const double _fallbackLat = 34.05; // Los Angeles
  static const double _fallbackLon = -118.24;
  static const Duration _locationTimeout = Duration(seconds: 8);
  static const Duration _requestTimeout = Duration(seconds: 10);

  final AppDatabase _db;
  final Dio _dio;
  final Future<({double lat, double lon})?> Function() _locate;

  Future<WeatherResult>? _inFlight;

  /// Closes the HTTP client.
  void close() => _dio.close();

  @override
  Future<WeatherResult> get({bool force = false}) {
    if (!force && _inFlight != null) return _inFlight!;
    final request = _load(force);
    _inFlight = request;
    unawaited(
      request.whenComplete(() {
        if (identical(_inFlight, request)) _inFlight = null;
      }),
    );
    return request;
  }

  Future<WeatherResult> _load(bool force) async {
    try {
      final cached = await _readCache();
      final isFresh =
          cached != null &&
          DateTime.now().toUtc().difference(cached.fetchedAt) < weatherCacheTtl;

      // A fresh cache for a real location is always reused. A fresh cache that
      // came from the fallback city is reused only if the device location is
      // still unavailable.
      if (!force && cached != null && isFresh && !cached.isFallback) {
        return _cachedResult(cached, offline: false);
      }

      final loc = await _resolveLocation();
      if (!force && cached != null && isFresh && loc.isFallback) {
        return _cachedResult(cached, offline: false);
      }

      try {
        final data = await _fetch(loc.lat, loc.lon);
        final fetchedAt = nowUtc();
        await _writeCache(
          data: data,
          fetchedAt: fetchedAt,
          lat: loc.lat,
          lon: loc.lon,
          isFallback: loc.isFallback,
        );
        return WeatherResult(
          data: data,
          fetchedAt: fetchedAt,
          isFallback: loc.isFallback,
        );
      } catch (e) {
        if (cached != null) return _cachedResult(cached, offline: true);
        return WeatherResult(error: e, isFallback: loc.isFallback);
      }
    } catch (e) {
      return WeatherResult(error: e);
    }
  }

  WeatherResult _cachedResult(_CachedWeather c, {required bool offline}) {
    return WeatherResult(
      data: c.data,
      fetchedAt: c.fetchedAt,
      isFallback: c.isFallback,
      isOffline: offline,
    );
  }

  /// Device location, or the default city if unavailable or slow. Never throws.
  Future<({double lat, double lon, bool isFallback})> _resolveLocation() async {
    try {
      final loc = await _locate().timeout(_locationTimeout);
      if (loc != null) {
        return (lat: loc.lat, lon: loc.lon, isFallback: false);
      }
    } catch (_) {
      // Fall through to the default city.
    }
    return (lat: _fallbackLat, lon: _fallbackLon, isFallback: true);
  }

  Future<WeatherData> _fetch(double lat, double lon) async {
    final url =
        '$_forecastUrl'
        '?latitude=$lat'
        '&longitude=$lon'
        '&current=temperature_2m,weather_code,wind_speed_10m'
        '&daily=weather_code,temperature_2m_max,temperature_2m_min'
        '&timezone=auto&forecast_days=5';
    final res = await _dio.get<Object?>(url);
    final body = res.data is String ? jsonDecode(res.data as String) : res.data;
    if (body is! Map) {
      throw const FormatException('Unexpected forecast payload');
    }
    return _normalize(body.cast<String, dynamic>());
  }

  Future<_CachedWeather?> _readCache() async {
    final query = _db.select(_db.weatherCache)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.fetchedAt)])
      ..limit(1);
    final rows = await query.get();
    if (rows.isEmpty) return null;
    final row = rows.first;
    try {
      final data = _decodeData(jsonDecode(row.json) as Map<String, dynamic>);
      return _CachedWeather(
        data: data,
        fetchedAt: row.fetchedAt.toUtc(),
        isFallback: row.isFallback,
      );
    } catch (_) {
      // Unreadable cache entry: treat as no cache.
      return null;
    }
  }

  Future<void> _writeCache({
    required WeatherData data,
    required DateTime fetchedAt,
    required double lat,
    required double lon,
    required bool isFallback,
  }) async {
    final json = jsonEncode(_encodeData(data));
    final query = _db.select(_db.weatherCache)
      ..where((t) => t.deletedAt.isNull())
      ..limit(1);
    final rows = await query.get();
    if (rows.isNotEmpty) {
      await (_db.update(_db.weatherCache)..where((t) => t.id.equals(rows.first.id)))
          .write(
        WeatherCacheCompanion(
          lat: Value(lat),
          lon: Value(lon),
          isFallback: Value(isFallback),
          json: Value(json),
          fetchedAt: Value(fetchedAt),
          updatedAt: Value(fetchedAt),
        ),
      );
    } else {
      await _db.into(_db.weatherCache).insert(
            WeatherCacheCompanion.insert(
              id: newId(),
              createdAt: fetchedAt,
              updatedAt: fetchedAt,
              lat: lat,
              lon: lon,
              isFallback: isFallback,
              json: json,
              fetchedAt: fetchedAt,
            ),
          );
    }
  }
}

class _CachedWeather {
  const _CachedWeather({
    required this.data,
    required this.fetchedAt,
    required this.isFallback,
  });

  final WeatherData data;
  final DateTime fetchedAt;
  final bool isFallback;
}

Dio _createDio() => Dio(
  BaseOptions(
    connectTimeout: OpenMeteoWeatherRepository._requestTimeout,
    receiveTimeout: OpenMeteoWeatherRepository._requestTimeout,
    sendTimeout: OpenMeteoWeatherRepository._requestTimeout,
  ),
);

/// Checks and requests permission at call time. Null when unavailable or denied.
Future<({double lat, double lon})?> _defaultLocate() async {
  if (!await Geolocator.isLocationServiceEnabled()) return null;
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return null;
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.low,
      timeLimit: Duration(seconds: 8),
    ),
  );
  return (lat: _round4(pos.latitude), lon: _round4(pos.longitude));
}

double _round4(double n) => (n * 10000).round() / 10000;

double? _asDouble(Object? v) => v is num && v.isFinite ? v.toDouble() : null;

int? _asInt(Object? v) => v is num && v.isFinite ? v.toInt() : null;

Object? _at(List<dynamic>? list, int i) =>
    list != null && i < list.length ? list[i] : null;

/// Open-Meteo JSON -> WeatherData. Throws FormatException if the payload has no temperature.
WeatherData _normalize(Map<String, dynamic> json) {
  final cur = (json['current'] as Map?)?.cast<String, dynamic>() ?? const {};
  final day = (json['daily'] as Map?)?.cast<String, dynamic>() ?? const {};
  final temp = _asDouble(cur['temperature_2m']);
  if (temp == null) {
    throw const FormatException('Unexpected forecast payload');
  }
  final times = (day['time'] as List?) ?? const [];
  final codes = (day['weather_code'] as List?) ?? const [];
  final maxs = (day['temperature_2m_max'] as List?) ?? const [];
  final mins = (day['temperature_2m_min'] as List?) ?? const [];

  final daily = <WeatherDay>[
    for (var i = 0; i < times.length; i++)
      WeatherDay(
        date: times[i].toString(),
        code: _asInt(_at(codes, i)),
        max: _asDouble(_at(maxs, i)),
        min: _asDouble(_at(mins, i)),
      ),
  ];

  return WeatherData(
    current: WeatherCurrent(
      temp: temp,
      code: _asInt(cur['weather_code']),
      wind: _asDouble(cur['wind_speed_10m']),
    ),
    daily: daily,
  );
}

Map<String, dynamic> _encodeData(WeatherData d) => {
  'current': {
    'temp': d.current.temp,
    'code': d.current.code,
    'wind': d.current.wind,
  },
  'daily': [
    for (final x in d.daily)
      {'date': x.date, 'code': x.code, 'max': x.max, 'min': x.min},
  ],
};

WeatherData _decodeData(Map<String, dynamic> json) {
  final cur = (json['current'] as Map?)?.cast<String, dynamic>() ?? const {};
  final days = (json['daily'] as List?) ?? const [];
  return WeatherData(
    current: WeatherCurrent(
      temp: _asDouble(cur['temp']),
      code: _asInt(cur['code']),
      wind: _asDouble(cur['wind']),
    ),
    daily: [
      for (final e in days)
        WeatherDay(
          date: (e as Map)['date'] as String,
          code: _asInt(e['code']),
          max: _asDouble(e['max']),
          min: _asDouble(e['min']),
        ),
    ],
  );
}
