import 'dart:io';

import 'package:daily/core/database/app_database.dart';
import 'package:daily/features/goals/data/drift_goals_repository.dart';
import 'package:daily/features/work/data/drift_work_repository.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

// Several databases are open at once in the schema-comparison test on purpose.
// Silence drift's debug-only warning about that.
void _silenceMultiDbWarning() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

/// Schema as shipped in schemaVersion 1 (HEAD). Column names follow drift's
/// snake_case defaults. Drift 2.35 stores DateTime as ISO-8601 TEXT by default
/// (verified against a fresh install: created_at is TEXT).
const List<String> _v1Ddl = [
  'CREATE TABLE events (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, title TEXT NOT NULL, '
      'type TEXT NOT NULL, date TEXT NOT NULL, time TEXT, repeat TEXT NOT NULL, '
      'notes TEXT, reminder_minutes INTEGER)',
  'CREATE TABLE habits (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, name TEXT NOT NULL, '
      'icon TEXT NOT NULL, schedule_type TEXT NOT NULL, weekdays TEXT NOT NULL, '
      'sort_order INTEGER NOT NULL)',
  'CREATE TABLE habit_logs (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, habit_id TEXT NOT NULL, '
      'date_key TEXT NOT NULL)',
  'CREATE TABLE goals (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, title TEXT NOT NULL, '
      'size TEXT NOT NULL, deadline TEXT, mode TEXT NOT NULL, '
      'manual_progress INTEGER NOT NULL, habit_id TEXT, target INTEGER)',
  'CREATE TABLE milestones (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, goal_id TEXT NOT NULL, '
      'title TEXT NOT NULL, done INTEGER NOT NULL, deadline TEXT, '
      'sort_order INTEGER NOT NULL)',
  'CREATE TABLE notes (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, title TEXT, body TEXT NOT NULL, '
      'linked_type TEXT, linked_id TEXT)',
  'CREATE TABLE weather_cache (id TEXT NOT NULL PRIMARY KEY, created_at TEXT NOT NULL, '
      'updated_at TEXT NOT NULL, deleted_at TEXT, lat REAL NOT NULL, '
      'lon REAL NOT NULL, is_fallback INTEGER NOT NULL, json TEXT NOT NULL, '
      'fetched_at TEXT NOT NULL)',
];

/// 2026-01-01T00:00:00Z and 2026-01-02T00:00:00Z in drift's text format.
const String _t0 = '2026-01-01T00:00:00.000Z';
const String _t1 = '2026-01-02T00:00:00.000Z';

/// Rows a real v1 user would have. Includes one soft-deleted row to check
/// tombstones survive the upgrade.
const List<String> _v1Rows = [
  "INSERT INTO events VALUES ('e1', '$_t0', '$_t0', NULL, 'Dentist', 'event', "
      "'2026-12-10', '09:30', 'none', NULL, 15)",
  "INSERT INTO events VALUES ('e2', '$_t0', '$_t0', '$_t1', 'Gone', 'event', "
      "'2026-12-11', NULL, 'none', NULL, NULL)",
  "INSERT INTO habits VALUES ('h1', '$_t0', '$_t0', NULL, 'Run', '🏃', 'daily', '', 0)",
  "INSERT INTO habit_logs VALUES ('l1', '$_t0', '$_t0', NULL, 'h1', '2026-11-30')",
  "INSERT INTO goals VALUES ('g1', '$_t0', '$_t0', NULL, 'Run 100 km', 'big', "
      "'2026-12-31', 'milestones', 0, NULL, NULL)",
  "INSERT INTO milestones VALUES ('m1', '$_t0', '$_t0', NULL, 'g1', 'First 10', 1, NULL, 0)",
  "INSERT INTO notes VALUES ('n1', '$_t0', '$_t0', NULL, NULL, 'hello', 'goal', 'g1')",
  "INSERT INTO weather_cache VALUES ('w1', '$_t0', '$_t0', NULL, 53.9, 27.56, 1, "
      "'{\"current\":{\"temp\":-3.0,\"code\":3,\"wind\":4.0},\"daily\":[]}', '$_t0')",
];

/// Opens [file] as the v1 database: the setup hook runs before drift checks
/// user_version, so the v1 tables and rows exist when AppDatabase migrates.
AppDatabase openAsV1(File file) {
  return AppDatabase.forTesting(
    NativeDatabase(
      file,
      setup: (raw) {
        for (final s in [..._v1Ddl, ..._v1Rows, 'PRAGMA user_version = 1']) {
          raw.execute(s);
        }
      },
    ),
  );
}

Future<int> userVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.read<int>('user_version');
}

/// Set of "name|type|notnull" for every column of [table].
Future<Set<String>> columnsOf(AppDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return {
    for (final r in rows)
      '${r.read<String>('name')}|${r.read<String>('type')}|${r.read<int>('notnull')}',
  };
}

void main() {
  _silenceMultiDbWarning();
  late Directory dir;
  late File file;
  AppDatabase? db;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('daily_migration_test_');
    file = File('${dir.path}/daily.sqlite');
  });

  tearDown(() async {
    await db?.close();
    db = null;
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('schemaVersion is 2', () {
    db = openTestDb();
    expect(db!.schemaVersion, 2);
  });

  test('fresh install creates all v2 tables and sets user_version 2', () async {
    db = openTestDb();
    expect(await userVersion(db!), 2);
    expect(await db!.select(db!.goalLogs).get(), isEmpty);
    expect(await db!.select(db!.workDays).get(), isEmpty);
    expect(await db!.select(db!.weatherCache).get(), isEmpty);
  });

  test('v1 -> v2 upgrade keeps every v1 row, including tombstones', () async {
    db = openAsV1(file);
    expect(await userVersion(db!), 2);

    final events = await db!.select(db!.events).get();
    expect(events.length, 2, reason: 'live and soft-deleted event both kept');
    final dentist = events.singleWhere((e) => e.id == 'e1');
    expect(dentist.title, 'Dentist');
    expect(dentist.time, '09:30');
    expect(dentist.reminderMinutes, 15);
    expect(dentist.createdAt.toUtc(), DateTime.utc(2026, 1, 1));
    expect(dentist.deletedAt, isNull);
    expect(events.singleWhere((e) => e.id == 'e2').deletedAt, isNotNull);

    final habits = await db!.select(db!.habits).get();
    expect(habits.single.name, 'Run');
    expect(habits.single.icon, '🏃');
    expect((await db!.select(db!.habitLogs).get()).single.dateKey, '2026-11-30');

    final goal = (await db!.select(db!.goals).get()).single;
    expect(goal.title, 'Run 100 km');
    expect(goal.deadline, '2026-12-31');
    expect(goal.mode, 'milestones');
    final ms = (await db!.select(db!.milestones).get()).single;
    expect(ms.done, isTrue);
    expect(ms.goalId, 'g1');

    final note = (await db!.select(db!.notes).get()).single;
    expect(note.linkedType, 'goal');
    expect(note.linkedId, 'g1');
  });

  test('v1 weather cache row gets cityName null and stays readable', () async {
    db = openAsV1(file);
    final row = (await db!.select(db!.weatherCache).get()).single;
    expect(row.cityName, isNull);
    expect(row.isFallback, isTrue);
    expect(row.lat, 53.9);
    expect(row.json, contains('"temp":-3.0'));
  });

  test('city_name column can be written after the upgrade', () async {
    db = openAsV1(file);
    await (db!.update(db!.weatherCache))
        .write(const WeatherCacheCompanion(cityName: Value<String?>('Minsk')));
    final row = (await db!.select(db!.weatherCache).get()).single;
    expect(row.cityName, 'Minsk');
  });

  test('goal_logs works after the upgrade (toggle through the repository)',
      () async {
    db = openAsV1(file);
    final goals = DriftGoalsRepository(db!);
    await goals.toggleGoalLog('g1', '2026-12-03');
    final logs = await goals.watchGoalLogs().first;
    expect(logs.single.goalId, 'g1');
    expect(logs.single.dateKey, '2026-12-03');
  });

  test('work_days works after the upgrade (set arrival through the repository)',
      () async {
    db = openAsV1(file);
    final work = DriftWorkRepository(db!);
    await work.setArrival('2026-12-07', DateTime.utc(2026, 12, 7, 6, 0));
    final day = await work.watchDay('2026-12-07').first;
    expect(day, isNotNull);
    expect(day!.arrivedAt, DateTime.utc(2026, 12, 7, 6, 0));
  });

  test('migrated tables have the same columns as a fresh v2 install', () async {
    db = openAsV1(file);
    final migrated = db!;
    final fresh = openTestDb();
    addTearDown(() => fresh.close());

    for (final table in ['weather_cache', 'goal_logs', 'work_days']) {
      expect(await columnsOf(migrated, table), await columnsOf(fresh, table),
          reason: table);
    }
  });

  test('reopening a migrated file does not migrate again or duplicate rows',
      () async {
    db = openAsV1(file);
    expect(await userVersion(db!), 2, reason: 'first open migrates v1 -> v2');
    await db!.close();
    db = AppDatabase.forTesting(NativeDatabase(file));
    expect(await userVersion(db!), 2);
    expect((await db!.select(db!.events).get()).length, 2);
    expect((await db!.select(db!.weatherCache).get()).length, 1);
  });

  test('clearNoteLinks still works on a migrated database', () async {
    db = openAsV1(file);
    await db!.clearNoteLinks(NoteLinkTypes.goal, 'g1', DateTime.now().toUtc());
    final note = (await db!.select(db!.notes).get()).single;
    expect(note.linkedType, isNull);
    expect(note.linkedId, isNull);
  });
}
