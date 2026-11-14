import 'dart:convert';
import 'dart:typed_data';

import 'package:daily/core/database/app_database.dart';
import 'package:daily/core/utils/ids.dart';
import 'package:daily/features/weather/data/open_meteo_weather_repository.dart';
import 'package:daily/features/weather/domain/weather_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

/// Scripted HTTP adapter: never touches the network.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  Future<ResponseBody> Function(RequestOptions options) handler;
  int calls = 0;
  final List<String> urls = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    calls += 1;
    urls.add(options.uri.toString());
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody okBody(Object payload) => ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, Object?> payload({double temp = 12.5}) => {
      'current': {
        'temperature_2m': temp,
        'weather_code': 61,
        'wind_speed_10m': 7.25,
      },
      'daily': {
        'time': ['2024-05-10', '2024-05-11'],
        'weather_code': [0, 61],
        'temperature_2m_max': [20.0, 15.5],
        'temperature_2m_min': [10.0, 8.0],
      },
    };

Future<ResponseBody> Function(RequestOptions) alwaysOk([double temp = 12.5]) =>
    (_) async => okBody(payload(temp: temp));

Future<ResponseBody> Function(RequestOptions) alwaysFail() => (o) async {
      throw DioException(
        requestOptions: o,
        type: DioExceptionType.connectionError,
        message: 'offline',
      );
    };

Future<({double lat, double lon})?> Function() locateAt(double lat, double lon) =>
    () async => (lat: lat, lon: lon);

Future<({double lat, double lon})?> Function() locateNull() => () async => null;

Future<({double lat, double lon})?> Function() locateThrows() =>
    () async => throw StateError('no GPS');

Dio dioWith(FakeAdapter a) => Dio()..httpClientAdapter = a;

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDb());
  tearDown(() async => db.close());

  test('fresh fetch returns data, writes cache, and a second get reuses it',
      () async {
    final adapter = FakeAdapter(alwaysOk(12.5));
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateAt(48.85, 2.35),
    );
    final r1 = await repo.get();
    expect(r1.error, isNull);
    expect(r1.data!.current.temp, 12.5);
    expect(r1.data!.current.code, 61);
    expect(r1.data!.current.wind, 7.25);
    expect(r1.data!.daily.length, 2);
    expect(r1.data!.daily.first.date, '2024-05-10');
    expect(r1.data!.daily.last.max, 15.5);
    expect(r1.isFallback, isFalse);
    expect(r1.isOffline, isFalse);
    expect(r1.fetchedAt!.isUtc, isTrue);
    expect(adapter.calls, 1);
    expect(adapter.urls.single, contains('latitude=48.85'));
    expect(adapter.urls.single, contains('longitude=2.35'));

    final r2 = await repo.get();
    expect(r2.data!.current.temp, 12.5);
    expect(adapter.calls, 1, reason: 'fresh cache must be reused');
  });

  test('force bypasses a fresh cache', () async {
    final adapter = FakeAdapter(alwaysOk());
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateAt(1, 1),
    );
    await repo.get();
    await repo.get(force: true);
    expect(adapter.calls, 2);
  });

  test('a fresh real-location cache does not call the location provider',
      () async {
    var located = 0;
    final adapter = FakeAdapter(alwaysOk());
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: () async {
        located += 1;
        return (lat: 1.0, lon: 1.0);
      },
    );
    await repo.get();
    await repo.get();
    expect(located, 1);
  });

  test('network failure with no cache returns error and no data', () async {
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(FakeAdapter(alwaysFail())),
      locate: locateAt(1, 1),
    );
    final r = await repo.get();
    expect(r.data, isNull);
    expect(r.fetchedAt, isNull);
    expect(r.error, isNotNull);
    expect(r.isOffline, isFalse);
  });

  test('forced refresh that fails returns the cached data marked offline',
      () async {
    final adapter = FakeAdapter(alwaysOk(9.0));
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateAt(1, 1),
    );
    await repo.get(); // caches 9.0
    adapter.handler = alwaysFail();
    final r = await repo.get(force: true);
    expect(r.error, isNull);
    expect(r.isOffline, isTrue);
    expect(r.data!.current.temp, 9.0);
    expect(r.data!.daily.first.date, '2024-05-10');
  });

  test('stale cache (older than 30 min) is refetched', () async {
    await db.into(db.weatherCache).insert(WeatherCacheCompanion.insert(
          id: newId(),
          createdAt: DateTime.now().toUtc(),
          updatedAt: DateTime.now().toUtc(),
          lat: 1,
          lon: 1,
          isFallback: false,
          json: jsonEncode({
            'current': {'temp': 1.0, 'code': 0, 'wind': 0.0},
            'daily': <Object>[],
          }),
          fetchedAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
        ));
    final adapter = FakeAdapter(alwaysOk(20.0));
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateAt(1, 1),
    );
    final r = await repo.get();
    expect(adapter.calls, 1);
    expect(r.data!.current.temp, 20.0);
    expect(r.isOffline, isFalse);
  });

  test('location unavailable falls back to the default city and flags it',
      () async {
    final adapter = FakeAdapter(alwaysOk());
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateNull(),
    );
    final r = await repo.get();
    expect(r.isFallback, isTrue);
    expect(r.data, isNotNull);
    expect(adapter.urls.single, contains('latitude=34.05'));
    expect(adapter.urls.single, contains('longitude=-118.24'));
  });

  test('location provider throwing falls back instead of failing', () async {
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(FakeAdapter(alwaysOk())),
      locate: locateThrows(),
    );
    final r = await repo.get();
    expect(r.isFallback, isTrue);
    expect(r.data, isNotNull);
    expect(r.error, isNull);
  });

  test('fresh fallback cache is reused while location stays unavailable',
      () async {
    final adapter = FakeAdapter(alwaysOk());
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateNull(),
    );
    await repo.get();
    final r = await repo.get();
    expect(adapter.calls, 1);
    expect(r.isFallback, isTrue);
  });

  test('fresh fallback cache is NOT reused once a real location is available',
      () async {
    final adapter = FakeAdapter(alwaysOk());
    var available = false;
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: () async => available ? (lat: 10.0, lon: 20.0) : null,
    );
    await repo.get();
    available = true;
    final r = await repo.get();
    expect(adapter.calls, 2);
    expect(r.isFallback, isFalse);
    expect(adapter.urls.last, contains('latitude=10.0'));
  });

  test('payload without a current temperature is an error, not a crash',
      () async {
    final adapter = FakeAdapter((_) async => okBody({'current': {}, 'daily': {}}));
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateAt(1, 1),
    );
    final r = await repo.get();
    expect(r.data, isNull);
    expect(r.error, isNotNull);
  });

  test('non-object payload is an error, not a crash', () async {
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(FakeAdapter((_) async => okBody(['oops']))),
      locate: locateAt(1, 1),
    );
    final r = await repo.get();
    expect(r.data, isNull);
    expect(r.error, isNotNull);
  });

  test('payload with numeric nulls keeps nulls instead of crashing', () async {
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(FakeAdapter((_) async => okBody({
            'current': {'temperature_2m': 3, 'weather_code': null},
            'daily': {
              'time': ['2024-05-10'],
              'weather_code': [null],
              'temperature_2m_max': [null],
              'temperature_2m_min': <Object?>[],
            },
          }))),
      locate: locateAt(1, 1),
    );
    final r = await repo.get();
    expect(r.error, isNull);
    expect(r.data!.current.temp, 3.0);
    expect(r.data!.current.code, isNull);
    expect(r.data!.daily.single.code, isNull);
    expect(r.data!.daily.single.max, isNull);
    expect(r.data!.daily.single.min, isNull);
  });

  test('concurrent get calls share one in-flight request', () async {
    final adapter = FakeAdapter(alwaysOk());
    final repo = OpenMeteoWeatherRepository(
      db,
      dio: dioWith(adapter),
      locate: locateAt(1, 1),
    );
    final results = await Future.wait([repo.get(), repo.get(), repo.get()]);
    expect(adapter.calls, 1);
    expect(results.every((r) => r.data != null), isTrue);
  });

  test('cache survives a new repository instance (persisted in the database)',
      () async {
    final a = FakeAdapter(alwaysOk(4.5));
    await OpenMeteoWeatherRepository(db, dio: dioWith(a), locate: locateAt(1, 1))
        .get();
    final b = FakeAdapter(alwaysFail());
    final r = await OpenMeteoWeatherRepository(db,
            dio: dioWith(b), locate: locateAt(1, 1))
        .get();
    expect(b.calls, 0, reason: 'fresh cache, so no request at all');
    expect(r.data!.current.temp, 4.5);
    expect(r.data!.daily.last.date, '2024-05-11');
  });

  test('WeatherResult default values', () {
    const r = WeatherResult();
    expect(r.data, isNull);
    expect(r.isFallback, isFalse);
    expect(r.isOffline, isFalse);
    expect(weatherCacheTtl, const Duration(minutes: 30));
  });
}
