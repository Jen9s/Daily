/// Goal progress logic. Pure Dart.
/// Port of goalProgress in prototype/js/logic.js.
library;

import '../../habits/domain/habit.dart';
import 'goal.dart';

/// Progress 0..100 (integer).
/// - manual: goal.manualProgress
/// - milestones: percent of done milestones (no milestones -> 0)
/// - habit: distinct live log days of the linked habit / target (target <= 0 -> 0)
int goalProgress(
  Goal goal,
  List<Milestone> milestones,
  List<HabitLog> logs,
) {
  double value = 0;

  switch (goal.mode) {
    case GoalMode.manual:
      value = goal.manualProgress.toDouble();
    case GoalMode.milestones:
      final ms = milestones
          .where((m) => m.deletedAt == null && m.goalId == goal.id)
          .toList();
      if (ms.isNotEmpty) {
        final doneCount = ms.where((m) => m.done).length;
        value = (100 * doneCount) / ms.length;
      }
    case GoalMode.habit:
      final target = goal.target ?? 0;
      final habitId = goal.habitId;
      if (target > 0 && habitId != null) {
        final seen = <String>{};
        for (final l in logs) {
          if (l.deletedAt == null && l.habitId == habitId) {
            seen.add(l.dateKey);
          }
        }
        value = (100 * seen.length) / target;
      }
  }

  final r = value.round();
  if (r < 0) return 0;
  if (r > 100) return 100;
  return r;
}
