/// Goal daily check-in helpers. Pure Dart (no Flutter imports).
library;

import '../domain/goal_log.dart';

/// Whether [goalId] has a live check-in on [dateKey] ('YYYY-MM-DD').
bool isGoalDoneOn(String goalId, String dateKey, List<GoalLog> logs) => logs.any(
  (l) => l.deletedAt == null && l.goalId == goalId && l.dateKey == dateKey,
);

/// Number of distinct days with a live check-in for [goalId].
int goalCheckinDays(String goalId, List<GoalLog> logs) {
  final days = <String>{};
  for (final l in logs) {
    if (l.deletedAt == null && l.goalId == goalId) days.add(l.dateKey);
  }
  return days.length;
}
