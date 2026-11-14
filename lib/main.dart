import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/database/seed.dart';
import 'core/locale_controller.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting(); // month/weekday names for en + ru
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();

  // First launch: add sample data in the language the user will see.
  final saved = prefs.getString('daily.lang');
  final russian = (saved ?? ui.PlatformDispatcher.instance.locale.languageCode) == 'ru';
  await seedIfEmpty(db, russian: russian);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
      ],
      child: const DailyApp(),
    ),
  );
}
