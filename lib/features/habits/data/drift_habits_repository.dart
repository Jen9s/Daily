import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ids.dart';
import '../domain/habit.dart';
import '../domain/habits_repository.dart';

class DriftHabitsRepository implements HabitsRepository {
  DriftHabitsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Habit>> watchAll() {
    final query = _db.select(_db.habits)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(_habitToDomain).toList(growable: false));
  }

  @override
  Stream<List<HabitLog>> watchLogs() {
    final query = _db.select(_db.habitLogs)..where((t) => t.deletedAt.isNull());
    return query.watch().map((rows) => rows.map(_logToDomain).toList(growable: false));
  }

  @override
  Future<Habit> add({
    required String name,
    required String icon,
    required ScheduleType scheduleType,
    List<int> weekdays = const [],
    int? sortOrder,
  }) async {
    final now = nowUtc();
    final id = newId();
    final order = sortOrder ?? await _nextSortOrder();
    await _db.into(_db.habits).insert(
          HabitsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: name,
            icon: icon,
            scheduleType: scheduleType.name,
            weekdays: _encodeWeekdays(weekdays),
            sortOrder: order,
          ),
        );
    final row = await (_db.select(_db.habits)..where((t) => t.id.equals(id))).getSingle();
    return _habitToDomain(row);
  }

  @override
  Future<void> update(Habit habit) {
    return (_db.update(_db.habits)
          ..where((t) => t.id.equals(habit.id) & t.deletedAt.isNull()))
        .write(
      HabitsCompanion(
        name: Value(habit.name),
        icon: Value(habit.icon),
        scheduleType: Value(habit.scheduleType.name),
        weekdays: Value(_encodeWeekdays(habit.weekdays)),
        sortOrder: Value(habit.sortOrder),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  @override
  Future<void> remove(String id) {
    return _db.transaction(() async {
      final now = nowUtc();
      await (_db.update(_db.habits)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
          .write(HabitsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await (_db.update(_db.habitLogs)
            ..where((t) => t.habitId.equals(id) & t.deletedAt.isNull()))
          .write(HabitLogsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await (_db.update(_db.goals)
            ..where((t) => t.habitId.equals(id) & t.deletedAt.isNull()))
          .write(GoalsCompanion(
            habitId: const Value<String?>(null),
            updatedAt: Value(now),
          ));
      await _db.clearNoteLinks(NoteLinkTypes.habit, id, now);
    });
  }

  @override
  Future<void> toggleLog(String habitId, String dateKey) {
    return _db.transaction(() async {
      final now = nowUtc();
      // No-op for unknown or soft-deleted habits.
      final habit = await (_db.select(_db.habits)
            ..where((t) => t.id.equals(habitId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (habit == null) return;
      final existing = await (_db.select(_db.habitLogs)
            ..where((t) =>
                t.habitId.equals(habitId) &
                t.dateKey.equals(dateKey) &
                t.deletedAt.isNull()))
          .get();
      if (existing.isNotEmpty) {
        for (final row in existing) {
          await (_db.update(_db.habitLogs)..where((t) => t.id.equals(row.id)))
              .write(HabitLogsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
        }
      } else {
        await _db.into(_db.habitLogs).insert(
              HabitLogsCompanion.insert(
                id: newId(),
                createdAt: now,
                updatedAt: now,
                habitId: habitId,
                dateKey: dateKey,
              ),
            );
      }
    });
  }

  Future<int> _nextSortOrder() async {
    final rows = await (_db.select(_db.habits)..where((t) => t.deletedAt.isNull())).get();
    if (rows.isEmpty) return 0;
    return rows.map((r) => r.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
  }

  Habit _habitToDomain(HabitRow r) {
    return Habit(
      id: r.id,
      name: r.name,
      icon: r.icon,
      scheduleType: ScheduleType.fromValue(r.scheduleType),
      weekdays: _decodeWeekdays(r.weekdays),
      sortOrder: r.sortOrder,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }

  HabitLog _logToDomain(HabitLogRow r) {
    return HabitLog(
      id: r.id,
      habitId: r.habitId,
      dateKey: r.dateKey,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }
}

/// [1, 3, 5] -> '1,3,5'. Sorted, unique, values outside 1..7 dropped.
String _encodeWeekdays(List<int> weekdays) {
  final valid = weekdays.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
  return valid.join(',');
}

/// '1,3,5' -> [1, 3, 5]. Empty or malformed parts are ignored.
List<int> _decodeWeekdays(String raw) {
  if (raw.trim().isEmpty) return const [];
  final out = <int>[];
  for (final part in raw.split(',')) {
    final n = int.tryParse(part.trim());
    if (n != null && n >= 1 && n <= 7 && !out.contains(n)) out.add(n);
  }
  out.sort();
  return out;
}
