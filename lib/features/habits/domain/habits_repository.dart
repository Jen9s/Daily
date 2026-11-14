import 'habit.dart';

/// Habit definitions and their daily logs. Implementations soft-delete.
abstract class HabitsRepository {
  /// Live (non-deleted) habits ordered by sortOrder.
  Stream<List<Habit>> watchAll();

  /// Live (non-deleted) logs for all habits. Re-emits on every change.
  Stream<List<HabitLog>> watchLogs();

  /// [sortOrder] defaults to after the last existing habit.
  Future<Habit> add({
    required String name,
    required String icon,
    required ScheduleType scheduleType,
    List<int> weekdays = const [],
    int? sortOrder,
  });

  /// Writes all editable fields of [habit] and bumps updatedAt.
  Future<void> update(Habit habit);

  /// Soft delete. Also soft-deletes the habit's logs, clears habitId on goals
  /// linked to it, and clears links on notes pointing at it.
  Future<void> remove(String id);

  /// Completes [dateKey] for [habitId] if not done, otherwise undoes it.
  Future<void> toggleLog(String habitId, String dateKey);
}
