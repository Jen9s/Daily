import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/weather_data.dart';
import '../domain/weather_repository.dart';

/// Forces a fresh forecast (bypasses the 30-minute cache), then reloads the card.
/// Used by pull-to-refresh and the Retry button.
Future<void> refreshWeather(WidgetRef ref) async {
  final locale = ref.read(effectiveLocaleProvider);
  await ref
      .read(weatherRepositoryProvider)
      .get(
        force: true,
        fallback: weatherFallbackFor(locale.languageCode),
        languageCode: locale.languageCode,
      );
  ref.invalidate(weatherProvider);
}

/// Translated condition name for a [WeatherKind].
String weatherKindLabel(AppLocalizations l, WeatherKind kind) => switch (kind) {
  WeatherKind.clear => l.wxClear,
  WeatherKind.mostlyClear => l.wxMostlyClear,
  WeatherKind.partlyCloudy => l.wxPartlyCloudy,
  WeatherKind.overcast => l.wxOvercast,
  WeatherKind.fog => l.wxFog,
  WeatherKind.drizzle => l.wxDrizzle,
  WeatherKind.freezingDrizzle => l.wxFreezingDrizzle,
  WeatherKind.rain => l.wxRain,
  WeatherKind.freezingRain => l.wxFreezingRain,
  WeatherKind.snow => l.wxSnow,
  WeatherKind.snowGrains => l.wxSnowGrains,
  WeatherKind.showers => l.wxShowers,
  WeatherKind.snowShowers => l.wxSnowShowers,
  WeatherKind.thunderstorm => l.wxThunderstorm,
  WeatherKind.thunderHail => l.wxThunderHail,
  WeatherKind.unknown => l.wxUnknown,
};

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String _temp(double? v) => v == null ? '–' : '${v.round()}°';

/// Current weather and a 5-day forecast, shown on the Today screen.
class WeatherCard extends ConsumerWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(weatherProvider);
    final result = async.value;

    if (result == null) {
      return SectionCard(
        title: l.todayWeather,
        child: async.hasError
            ? _ErrorBody(onRetry: () => refreshWeather(ref))
            : const _LoadingBody(),
      );
    }

    final data = result.data;
    if (data == null) {
      return SectionCard(
        title: l.todayWeather,
        child: _ErrorBody(onRetry: () => refreshWeather(ref)),
      );
    }

    return SectionCard(
      // Real location: its city name (or just "Weather" if the lookup failed); fallback: the default city.
      title: result.cityName != null
          ? l.weatherCity(result.cityName!)
          : (result.isFallback ? l.weatherCity(l.cityDefault) : l.todayWeather),
      child: _WeatherBody(result: result, data: data),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(l.weatherLoading, style: TextStyle(color: context.palette.muted)),
        ),
      ],
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.weatherError, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonal(onPressed: onRetry, child: Text(l.weatherRetry)),
        ),
      ],
    );
  }
}

class _WeatherBody extends StatelessWidget {
  const _WeatherBody({required this.result, required this.data});

  final WeatherResult result;
  final WeatherData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final p = context.palette;
    final cur = data.current;
    final kind = describeCode(cur.code);
    final windText = cur.wind == null ? '–' : cur.wind!.round().toString();
    final fetchedAt = result.fetchedAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(kind.emoji, style: const TextStyle(fontSize: 56, height: 1)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _temp(cur.temp),
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1.1),
                  ),
                  Text(
                    weatherKindLabel(l, kind),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    l.weatherWind(windText),
                    style: TextStyle(color: p.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (result.isFallback) _Notice(text: l.weatherFallback(l.cityDefault)),
        if (result.isOffline && fetchedAt != null)
          _Notice(
            text: l.weatherOffline(
              DateFormat('d MMM, HH:mm', locale).format(fetchedAt.toLocal()),
            ),
          ),
        if (data.daily.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            l.weatherForecast,
            style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final day in data.daily.take(5))
                Expanded(child: _DayTile(day: day, locale: locale)),
            ],
          ),
        ],
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text, style: TextStyle(color: context.palette.muted, fontSize: 13)),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.locale});

  final WeatherDay day;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    final date = fromDateKey(day.date);
    final label = date == null ? '–' : _cap(DateFormat('E', locale).format(date));
    final kind = describeCode(day.code);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.muted, fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(kind.emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            _temp(day.max),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          Text(
            _temp(day.min),
            style: TextStyle(color: p.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
