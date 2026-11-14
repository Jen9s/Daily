import 'package:daily/core/database/app_database.dart';
import 'package:drift/native.dart';

/// Fresh in-memory database for one test. Call [AppDatabase.close] in tearDown.
AppDatabase openTestDb() => AppDatabase.forTesting(NativeDatabase.memory());
