/// Habit schedule and streak logic. Pure Dart.
/// Port of isDue / currentStreak / bestStreak / completionRate in prototype/js/logic.js.
/// Streaks are computed from logs, never stored.
library;

import '../../../core/utils/date_utils.dart';
import 'habit.dart';

/// Whether [habit] is scheduled on [dateKey] ('YYYY-MM-DD').
bool isDue(Habit habit, String dateKey) {
  if (habit.scheduleType == ScheduleType.weekdays) {
    final d = fromDateKey(dateKey);
    if (d == null) return false;
    return habit.weekdays.contains(d.weekday);
  }
  return true;
}

Set<String> _doneKeys(String habitId, List<HabitLog> logs) {
  final set = <String>{};
  for (final l in logs) {
    if (l.deletedAt == null && l.habitId == habitId) set.add(l.dateKey);
  }
  return set;
}

int _clampPercent(num value) {
  final r = value.round();
  if (r < 0) return 0;
  if (r > 100) return 100;
  return r;
}

/// Consecutive completed DUE days ending [todayKey]. If today is due but not
/// done yet, the streak is kept (counted from yesterday). Non-due days neither
/// count nor break it.
int currentStreak(Habit habit, List<HabitLog> logs, String todayKey) {
  final done = _doneKeys(habit.id, logs);
  final start = fromDateKey(todayKey);
  if (start == null) return 0;
  var cur = start;
  var streak = 0;
  for (var i = 0; i < 3660; i++) {
    final key = toDateKey(cur);
    if (isDue(habit, key)) {
      if (done.contains(key)) {
        streak += 1;
      } else if (i > 0) {
        break;
      }
    }
    cur = addDays(cur, -1);
  }
  return streak;
}

/// Longest run of consecutive completed due days across all logs.
int bestStreak(Habit habit, List<HabitLog> logs) {
  final done = _doneKeys(habit.id, logs);
  final keys = done.where((k) => fromDateKey(k) != null).toList()..sort();
  if (keys.isEmpty) return 0;
  var cur = fromDateKey(keys.first)!;
  final end = fromDateKey(keys.last)!;
  var run = 0;
  var best = 0;
  for (; !cur.isAfter(end); cur = addDays(cur, 1)) {
    final key = toDateKey(cur);
    if (!isDue(habit, key)) continue;
    if (done.contains(key)) {
      run += 1;
      if (run > best) best = run;
    } else {
      run = 0;
    }
  }
  return best;
}

/// Percent (0..100) of due days completed in the last [days] days, [todayKey] included.
/// A due day today that is not done yet is left out of the denominator.
int completionRate(
  Habit habit,
  List<HabitLog> logs,
  int days,
  String todayKey,
) {
  if (days <= 0) return 0;
  final done = _doneKeys(habit.id, logs);
  final start = fromDateKey(todayKey);
  if (start == null) return 0;
  var cur = start;
  var due = 0;
  var hit = 0;
  for (var i = 0; i < days; i++) {
    final key = toDateKey(cur);
    if (isDue(habit, key)) {
      if (done.contains(key)) {
        due += 1;
        hit += 1;
      } else if (i > 0) {
        due += 1;
      }
    }
    cur = addDays(cur, -1);
  }
  if (due == 0) return 0;
  return _clampPercent((hit / due) * 100);
}
