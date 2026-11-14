import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Supported UI languages.
const supportedLocales = [Locale('en'), Locale('ru')];

const _prefsKey = 'daily.lang';

/// Must be overridden in main() with the loaded [SharedPreferences].
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

/// The app language. null = follow the phone's language (falls back to English).
final localeProvider = NotifierProvider<LocaleController, Locale?>(LocaleController.new);

class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.read(sharedPreferencesProvider).getString(_prefsKey);
    return code == null ? null : Locale(code);
  }

  Future<void> set(Locale? locale) async {
    state = locale;
    final prefs = ref.read(sharedPreferencesProvider);
    if (locale == null) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, locale.languageCode);
    }
  }

  /// Switches EN ↔ RU based on the language currently shown.
  Future<void> toggle(Locale current) => set(Locale(current.languageCode == 'ru' ? 'en' : 'ru'));
}

/// Resolves the phone locale to one we support.
Locale resolveLocale(Locale? device) {
  if (device != null && device.languageCode == 'ru') return const Locale('ru');
  return const Locale('en');
}
