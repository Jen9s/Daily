import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Columns every synced table has. Timestamps are stored in UTC.
/// Soft delete: rows are never hard-deleted; queries filter `deletedAt IS NULL`.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('EventRow')
class Events extends Table with SyncColumns {
  @override
  String get tableName => 'events';

  TextColumn get title => text()();
  /// 'event' | 'meeting' | 'birthday' | 'class' | 'reminder'
  TextColumn get type => text()();
  /// 'YYYY-MM-DD' (local calendar day of the first occurrence)
  TextColumn get date => text()();
  /// 'HH:MM' or null for all-day
  TextColumn get time => text().nullable()();
  /// 'none' | 'daily' | 'weekly' | 'monthly' | 'yearly'
  TextColumn get repeat => text()();
  TextColumn get notes => text().nullable()();
  /// Minutes before start for notifications; null = no reminder.
  IntColumn get reminderMinutes => integer().nullable()();
}

@DataClassName('HabitRow')
class Habits extends Table with SyncColumns {
  @override
  String get tableName => 'habits';

  TextColumn get name => text()();
  /// Emoji.
  TextColumn get icon => text()();
  /// 'daily' | 'weekdays'
  TextColumn get scheduleType => text()();
  /// Comma-separated ints 1..7 (1 = Monday ... 7 = Sunday). Empty for daily.
  TextColumn get weekdays => text()();
  IntColumn get sortOrder => integer()();
}

@DataClassName('HabitLogRow')
class HabitLogs extends Table with SyncColumns {
  @override
  String get tableName => 'habit_logs';

  TextColumn get habitId => text()();
  /// 'YYYY-MM-DD'
  TextColumn get dateKey => text()();
}

@DataClassName('GoalRow')
class Goals extends Table with SyncColumns {
  @override
  String get tableName => 'goals';

  TextColumn get title => text()();
  /// 'big' | 'small'
  TextColumn get size => text()();
  /// 'YYYY-MM-DD' or null
  TextColumn get deadline => text().nullable()();
  /// 'manual' | 'milestones' | 'habit'
  TextColumn get mode => text()();
  IntColumn get manualProgress => integer()();
  TextColumn get habitId => text().nullable()();
  IntColumn get target => integer().nullable()();
}

@DataClassName('MilestoneRow')
class Milestones extends Table with SyncColumns {
  @override
  String get tableName => 'milestones';

  TextColumn get goalId => text()();
  TextColumn get title => text()();
  BoolColumn get done => boolean()();
  /// 'YYYY-MM-DD' or null
  TextColumn get deadline => text().nullable()();
  IntColumn get sortOrder => integer()();
}

@DataClassName('NoteRow')
class Notes extends Table with SyncColumns {
  @override
  String get tableName => 'notes';

  TextColumn get title => text().nullable()();
  TextColumn get body => text()();
  /// 'event' | 'habit' | 'goal' or null
  TextColumn get linkedType => text().nullable()();
  TextColumn get linkedId => text().nullable()();
}

@DataClassName('WeatherCacheRow')
class WeatherCache extends Table with SyncColumns {
  @override
  String get tableName => 'weather_cache';

  RealColumn get lat => real()();
  RealColumn get lon => real()();
  BoolColumn get isFallback => boolean()();
  /// JSON-encoded WeatherData.
  TextColumn get json => text()();
  DateTimeColumn get fetchedAt => dateTime()();
  /// Locality name from reverse geocoding; null for the fallback city.
  TextColumn get cityName => text().nullable()();
}

@DataClassName('GoalLogRow')
class GoalLogs extends Table with SyncColumns {
  @override
  String get tableName => 'goal_logs';

  TextColumn get goalId => text()();
  /// 'YYYY-MM-DD' (local calendar day of the check-in)
  TextColumn get dateKey => text()();
}

@DataClassName('WorkDayRow')
class WorkDays extends Table with SyncColumns {
  @override
  String get tableName => 'work_days';

  /// 'YYYY-MM-DD' (local calendar day). One live row per day.
  TextColumn get dateKey => text()();
  /// UTC instant of arrival, or null.
  DateTimeColumn get arrivedAt => dateTime().nullable()();
  /// UTC instant of departure, or null.
  DateTimeColumn get leftAt => dateTime().nullable()();
}

@DataClassName('WorkBreakRow')
class WorkBreaks extends Table with SyncColumns {
  @override
  String get tableName => 'work_breaks';

  /// 'YYYY-MM-DD' (local calendar day of the break).
  TextColumn get dateKey => text()();
  /// UTC instant the user stepped away.
  DateTimeColumn get startAt => dateTime()();
  /// UTC instant the user came back; null while the break is open.
  DateTimeColumn get endAt => dateTime().nullable()();
}

/// Stored values of Notes.linkedType.
abstract final class NoteLinkTypes {
  static const String event = 'event';
  static const String habit = 'habit';
  static const String goal = 'goal';
}

@DriftDatabase(
  tables: [
    Events,
    Habits,
    HabitLogs,
    Goals,
    Milestones,
    Notes,
    WeatherCache,
    GoalLogs,
    WorkDays,
    WorkBreaks,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'daily'));

  /// For tests: pass an in-memory executor.
  AppDatabase.forTesting(super.executor);

  /// v1: events, habits, habit_logs, goals, milestones, notes, weather_cache.
  /// v2: + goal_logs, work_days, weather_cache.city_name.
  /// v3: + work_breaks.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(goalLogs);
        await m.createTable(workDays);
        await m.addColumn(weatherCache, weatherCache.cityName);
      }
      if (from < 3) {
        await m.createTable(workBreaks);
      }
    },
  );

  /// Clears the link on every live note pointing at [linkedType]/[linkedId]
  /// (called when the linked event, habit or goal is soft-deleted).
  Future<void> clearNoteLinks(
    String linkedType,
    String linkedId,
    DateTime now,
  ) {
    return (update(notes)..where(
          (t) =>
              t.linkedType.equals(linkedType) &
              t.linkedId.equals(linkedId) &
              t.deletedAt.isNull(),
        ))
        .write(
          NotesCompanion(
            linkedType: const Value<String?>(null),
            linkedId: const Value<String?>(null),
            updatedAt: Value(now),
          ),
        );
  }
}
