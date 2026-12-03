import 'weather_data.dart';

/// Cached weather is reused for this long.
const Duration weatherCacheTtl = Duration(minutes: 30);

/// Coordinates used when the device location is unavailable.
class WeatherFallback {
  const WeatherFallback({required this.lat, required this.lon});

  final double lat;
  final double lon;
}

/// Los Angeles, used for English.
const WeatherFallback losAngelesFallback = WeatherFallback(lat: 34.05, lon: -118.24);

/// Minsk, used for Russian.
const WeatherFallback minskFallback = WeatherFallback(lat: 53.90, lon: 27.56);

/// Fallback city for [languageCode] ('ru' -> Minsk, anything else -> Los Angeles).
WeatherFallback weatherFallbackFor(String languageCode) =>
    languageCode == 'ru' ? minskFallback : losAngelesFallback;

/// Outcome of [WeatherRepository.get].
class WeatherResult {
  const WeatherResult({
    this.data,
    this.fetchedAt,
    this.cityName,
    this.isFallback = false,
    this.isOffline = false,
    this.error,
  });

  /// Null when there is no data at all (no fresh response and no cache).
  final WeatherData? data;

  /// UTC time the data was fetched. Null when [data] is null.
  final DateTime? fetchedAt;

  /// Locality name for the device location. Null for the fallback city
  /// (the UI shows the localized default name) and when geocoding failed.
  final String? cityName;

  /// True when the data is for the default city, not the device location.
  final bool isFallback;

  /// True when this is cached data shown because the network request failed.
  final bool isOffline;

  /// Set when [data] is null: the failure that caused it.
  final Object? error;
}

abstract class WeatherRepository {
  /// Returns cached data when it is under [weatherCacheTtl] old (unless [force]),
  /// otherwise fetches a fresh forecast. [fallback] is used when the device
  /// location is unavailable; [languageCode] is used for reverse geocoding.
  /// Never throws.
  Future<WeatherResult> get({
    bool force = false,
    required WeatherFallback fallback,
    String languageCode = 'en',
  });
}
