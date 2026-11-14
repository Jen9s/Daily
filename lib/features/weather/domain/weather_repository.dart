import 'weather_data.dart';

/// Cached weather is reused for this long.
const Duration weatherCacheTtl = Duration(minutes: 30);

/// Outcome of [WeatherRepository.get].
class WeatherResult {
  const WeatherResult({
    this.data,
    this.fetchedAt,
    this.isFallback = false,
    this.isOffline = false,
    this.error,
  });

  /// Null when there is no data at all (no fresh response and no cache).
  final WeatherData? data;

  /// UTC time the data was fetched. Null when [data] is null.
  final DateTime? fetchedAt;

  /// True when the data is for the default city, not the device location.
  final bool isFallback;

  /// True when this is cached data shown because the network request failed.
  final bool isOffline;

  /// Set when [data] is null: the failure that caused it.
  final Object? error;
}

abstract class WeatherRepository {
  /// Returns cached data when it is under [weatherCacheTtl] old (unless [force]),
  /// otherwise fetches a fresh forecast. Never throws.
  Future<WeatherResult> get({bool force = false});
}
