/// Deadline reminder planning. Pure Dart (no Flutter imports).
library;

import '../../features/goals/domain/goal.dart';
import '../utils/date_utils.dart';

enum ReminderKind { goal, milestone }

/// One local notification to schedule.
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.kind,
    required this.itemId,
    required this.title,
    required this.deadlineKey,
    required this.daysBefore,
    required this.fireAtLocal,
  });

  /// Stable notification id (31-bit, see [reminderId]).
  final int id;
  final ReminderKind kind;

  /// Goal id or milestone id.
  final String itemId;

  /// Goal or milestone title.
  final String title;

  /// 'YYYY-MM-DD' deadline.
  final String deadlineKey;

  /// 7 or 1.
  final int daysBefore;

  /// Local wall-clock time to show the notification.
  final DateTime fireAtLocal;
}

/// Days before a deadline at which a reminder fires.
const List<int> deadlineReminderDaysBefore = [7, 1];

/// Reminders for live goals and live, not-done milestones that have a deadline:
/// at [hour]:00 local, [deadlineReminderDaysBefore] days before the deadline.
/// Reminders whose time is not after [now] are skipped.
List<PlannedReminder> planDeadlineReminders({
  required List<Goal> goals,
  required List<Milestone> milestones,
  required DateTime now,
  int hour = 9,
}) {
  final liveGoals = goals.where((g) => g.deletedAt == null).toList(growable: false);
  final liveGoalIds = {for (final g in liveGoals) g.id};
  final out = <PlannedReminder>[];

  for (final g in liveGoals) {
    final deadline = g.deadline;
    if (deadline == null) continue;
    _addReminders(
      out,
      kind: ReminderKind.goal,
      itemId: g.id,
      title: g.title,
      deadlineKey: deadline,
      now: now,
      hour: hour,
    );
  }

  for (final m in milestones) {
    if (m.deletedAt != null || m.done) continue;
    if (!liveGoalIds.contains(m.goalId)) continue;
    final deadline = m.deadline;
    if (deadline == null) continue;
    _addReminders(
      out,
      kind: ReminderKind.milestone,
      itemId: m.id,
      title: m.title,
      deadlineKey: deadline,
      now: now,
      hour: hour,
    );
  }

  return out;
}

void _addReminders(
  List<PlannedReminder> out, {
  required ReminderKind kind,
  required String itemId,
  required String title,
  required String deadlineKey,
  required DateTime now,
  required int hour,
}) {
  final deadline = fromDateKey(deadlineKey);
  if (deadline == null) return;
  for (final daysBefore in deadlineReminderDaysBefore) {
    final day = addDays(deadline, -daysBefore);
    final fireAt = DateTime(day.year, day.month, day.day, hour);
    if (!fireAt.isAfter(now)) continue;
    out.add(
      PlannedReminder(
        id: reminderId(kind, itemId, daysBefore),
        kind: kind,
        itemId: itemId,
        title: title,
        deadlineKey: deadlineKey,
        daysBefore: daysBefore,
        fireAtLocal: fireAt,
      ),
    );
  }
}

/// Deterministic 31-bit notification id from kind, item id and days before
/// (FNV-1a, 32-bit, top bit cleared). Dart's String.hashCode is not stable
/// across runs, so it is not used.
int reminderId(ReminderKind kind, String itemId, int daysBefore) {
  final s = '${kind.name}|$itemId|$daysBefore';
  var h = 0x811c9dc5;
  for (final unit in s.codeUnits) {
    h ^= unit;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}
