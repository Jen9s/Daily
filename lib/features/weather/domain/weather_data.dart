/// Weather domain models and WMO code mapping. Pure Dart (no Flutter imports).
/// Port of describeCode in prototype/js/weather.js. The UI maps [WeatherKind]
/// to translated text via `wx.<name>` keys (e.g. wx.mostlyClear, wx.unknown).
library;

/// Weather condition with its emoji. Enum names match the prototype's i18n key suffixes.
enum WeatherKind {
  clear('☀️'),
  mostlyClear('🌤️'),
  partlyCloudy('⛅'),
  overcast('☁️'),
  fog('🌫️'),
  drizzle('🌦️'),
  freezingDrizzle('🌧️'),
  rain('🌧️'),
  freezingRain('🌧️'),
  snow('❄️'),
  snowGrains('❄️'),
  showers('🌦️'),
  snowShowers('🌨️'),
  thunderstorm('⛈️'),
  thunderHail('⛈️'),
  unknown('❔');

  const WeatherKind(this.emoji);

  final String emoji;
}

const Map<int, WeatherKind> _wmoKinds = {
  0: WeatherKind.clear,
  1: WeatherKind.mostlyClear,
  2: WeatherKind.partlyCloudy,
  3: WeatherKind.overcast,
  45: WeatherKind.fog,
  48: WeatherKind.fog,
  51: WeatherKind.drizzle,
  53: WeatherKind.drizzle,
  55: WeatherKind.drizzle,
  56: WeatherKind.freezingDrizzle,
  57: WeatherKind.freezingDrizzle,
  61: WeatherKind.rain,
  63: WeatherKind.rain,
  65: WeatherKind.rain,
  66: WeatherKind.freezingRain,
  67: WeatherKind.freezingRain,
  71: WeatherKind.snow,
  73: WeatherKind.snow,
  75: WeatherKind.snow,
  77: WeatherKind.snowGrains,
  80: WeatherKind.showers,
  81: WeatherKind.showers,
  82: WeatherKind.showers,
  85: WeatherKind.snowShowers,
  86: WeatherKind.snowShowers,
  95: WeatherKind.thunderstorm,
  96: WeatherKind.thunderHail,
  99: WeatherKind.thunderHail,
};

/// WMO weather code -> [WeatherKind]. Null or unknown codes give [WeatherKind.unknown].
WeatherKind describeCode(int? code) {
  if (code == null) return WeatherKind.unknown;
  return _wmoKinds[code] ?? WeatherKind.unknown;
}

/// Current conditions. Any field may be null if the provider omitted it.
class WeatherCurrent {
  const WeatherCurrent({this.temp, this.code, this.wind});

  /// Celsius.
  final double? temp;

  /// WMO code.
  final int? code;

  /// km/h.
  final double? wind;
}

class WeatherDay {
  const WeatherDay({required this.date, this.code, this.max, this.min});

  /// 'YYYY-MM-DD' (location-local day, as returned by the provider).
  final String date;
  final int? code;

  /// Celsius.
  final double? max;

  /// Celsius.
  final double? min;
}

class WeatherData {
  const WeatherData({required this.current, required this.daily});

  final WeatherCurrent current;

  /// Forecast days, in provider order (5 days requested).
  final List<WeatherDay> daily;
}
