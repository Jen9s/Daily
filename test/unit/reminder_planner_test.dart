import 'package:daily/core/notifications/reminder_planner.dart';
import 'package:daily/features/goals/domain/goal.dart';
import 'package:flutter_test/flutter_test.dart';

final _created = DateTime.utc(2026, 1, 1);

Goal goal({
  String id = 'g1',
  String title = 'Goal',
  String? deadline,
  DateTime? deletedAt,
}) =>
    Goal(
      id: id,
      title: title,
      size: GoalSize.big,
      mode: GoalMode.manual,
      manualProgress: 0,
      createdAt: _created,
      updatedAt: _created,
      deadline: deadline,
      deletedAt: deletedAt,
    );

Milestone milestone({
  String id = 'm1',
  String goalId = 'g1',
  String title = 'Milestone',
  bool done = false,
  String? deadline,
  DateTime? deletedAt,
}) =>
    Milestone(
      id: id,
      goalId: goalId,
      title: title,
      done: done,
      sortOrder: 0,
      createdAt: _created,
      updatedAt: _created,
      deadline: deadline,
      deletedAt: deletedAt,
    );

/// Independent 31-bit FNV-1a reference, computed with BigInt so no 64-bit
/// overflow concerns apply.
int referenceId(ReminderKind kind, String itemId, int daysBefore) {
  final s = '${kind.name}|$itemId|$daysBefore';
  var h = BigInt.from(0x811c9dc5);
  final prime = BigInt.from(0x01000193);
  final mask32 = BigInt.from(0xffffffff);
  for (final u in s.codeUnits) {
    h = ((h ^ BigInt.from(u)) * prime) & mask32;
  }
  return (h & BigInt.from(0x7fffffff)).toInt();
}

void main() {
  group('planDeadlineReminders: basic dates', () {
    test('goal deadline 2026-12-20 -> 7d at 12-13 09:00 and 1d at 12-19 09:00',
        () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2026-12-20')],
        milestones: const [],
        now: DateTime(2026, 12, 1),
      );
      expect(out.length, 2);
      final seven = out.singleWhere((r) => r.daysBefore == 7);
      final one = out.singleWhere((r) => r.daysBefore == 1);
      expect(seven.fireAtLocal, DateTime(2026, 12, 13, 9));
      expect(one.fireAtLocal, DateTime(2026, 12, 19, 9));
      expect(seven.kind, ReminderKind.goal);
      expect(seven.itemId, 'g1');
      expect(seven.title, 'Goal');
      expect(seven.deadlineKey, '2026-12-20');
    });

    test('every reminder fires at local 09:00 exactly', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2027-03-15')],
        milestones: const [],
        now: DateTime(2026, 1, 1),
      );
      for (final r in out) {
        expect(r.fireAtLocal.hour, 9);
        expect(r.fireAtLocal.minute, 0);
        expect(r.fireAtLocal.second, 0);
        expect(r.fireAtLocal.isUtc, isFalse);
      }
    });

    test('custom hour is honoured', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2026-12-20')],
        milestones: const [],
        now: DateTime(2026, 1, 1),
        hour: 18,
      );
      expect(out.every((r) => r.fireAtLocal.hour == 18), isTrue);
    });

    test('goal without deadline produces no reminders', () {
      final out = planDeadlineReminders(
        goals: [goal()],
        milestones: const [],
        now: DateTime(2026, 1, 1),
      );
      expect(out, isEmpty);
    });

    test('invalid deadline strings produce no reminders and do not throw', () {
      for (final bad in ['2026-02-30', 'bogus', '2026-13-01', '', '26-12-20']) {
        final out = planDeadlineReminders(
          goals: [goal(deadline: bad)],
          milestones: [milestone(deadline: bad)],
          now: DateTime(2026, 1, 1),
        );
        expect(out, isEmpty, reason: 'deadline "$bad"');
      }
    });
  });

  group('planDeadlineReminders: skipping past times', () {
    final deadline = '2026-12-20'; // 7d -> 12-13 09:00, 1d -> 12-19 09:00

    test('both reminders in the future are kept', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: deadline)],
        milestones: const [],
        now: DateTime(2026, 12, 1),
      );
      expect(out.map((r) => r.daysBefore).toList()..sort(), [1, 7]);
    });

    test('now after the 7d time but before the 1d time keeps only 1d', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: deadline)],
        milestones: const [],
        now: DateTime(2026, 12, 14, 10),
      );
      expect(out.map((r) => r.daysBefore).toList(), [1]);
    });

    test('now exactly at a fire time skips that reminder (not after now)', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: deadline)],
        milestones: const [],
        now: DateTime(2026, 12, 13, 9),
      );
      expect(out.map((r) => r.daysBefore).toList(), [1]);
    });

    test('one minute before the 7d fire time still includes it', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: deadline)],
        milestones: const [],
        now: DateTime(2026, 12, 13, 8, 59),
      );
      expect(out.map((r) => r.daysBefore).toSet(), {7, 1});
    });

    test('after both fire times nothing is planned', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: deadline)],
        milestones: const [],
        now: DateTime(2026, 12, 19, 9, 0, 1),
      );
      expect(out, isEmpty);
    });

    test('deadline already past produces nothing', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2020-01-01')],
        milestones: [milestone(deadline: '2020-01-01')],
        now: DateTime(2026, 1, 1),
      );
      expect(out, isEmpty);
    });

    test('deadline today: 7d and 1d are both in the past', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2026-12-03')],
        milestones: const [],
        now: DateTime(2026, 12, 3, 8),
      );
      expect(out, isEmpty);
    });
  });

  group('planDeadlineReminders: calendar boundaries', () {
    test('leap year: deadline 2028-03-01 -> 1d is 2028-02-29', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2028-03-01')],
        milestones: const [],
        now: DateTime(2028, 1, 1),
      );
      expect(out.singleWhere((r) => r.daysBefore == 1).fireAtLocal,
          DateTime(2028, 2, 29, 9));
      expect(out.singleWhere((r) => r.daysBefore == 7).fireAtLocal,
          DateTime(2028, 2, 23, 9));
    });

    test('non-leap year: deadline 2026-03-01 -> 1d is 2026-02-28', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2026-03-01')],
        milestones: const [],
        now: DateTime(2026, 1, 1),
      );
      expect(out.singleWhere((r) => r.daysBefore == 1).fireAtLocal,
          DateTime(2026, 2, 28, 9));
      expect(out.singleWhere((r) => r.daysBefore == 7).fireAtLocal,
          DateTime(2026, 2, 22, 9));
    });

    test('year boundary: deadline 2027-01-03 -> 7d is 2026-12-27', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2027-01-03')],
        milestones: const [],
        now: DateTime(2026, 12, 1),
      );
      expect(out.singleWhere((r) => r.daysBefore == 7).fireAtLocal,
          DateTime(2026, 12, 27, 9));
      expect(out.singleWhere((r) => r.daysBefore == 1).fireAtLocal,
          DateTime(2027, 1, 2, 9));
    });

    test('deadline 2027-01-01 -> 1d is 2026-12-31 (year rollover)', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2027-01-01')],
        milestones: const [],
        now: DateTime(2026, 12, 1),
      );
      expect(out.singleWhere((r) => r.daysBefore == 1).fireAtLocal,
          DateTime(2026, 12, 31, 9));
    });
  });

  group('planDeadlineReminders: milestones and deletions', () {
    test('live, not-done milestone with deadline gets milestone reminders', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: null)],
        milestones: [milestone(deadline: '2026-12-20', title: 'First 10')],
        now: DateTime(2026, 12, 1),
      );
      expect(out.length, 2);
      expect(out.every((r) => r.kind == ReminderKind.milestone), isTrue);
      expect(out.every((r) => r.itemId == 'm1'), isTrue);
      expect(out.first.title, 'First 10');
    });

    test('done milestone produces no reminders', () {
      final out = planDeadlineReminders(
        goals: [goal()],
        milestones: [milestone(deadline: '2026-12-20', done: true)],
        now: DateTime(2026, 12, 1),
      );
      expect(out, isEmpty);
    });

    test('soft-deleted milestone produces no reminders', () {
      final out = planDeadlineReminders(
        goals: [goal()],
        milestones: [
          milestone(deadline: '2026-12-20', deletedAt: DateTime.utc(2026, 6)),
        ],
        now: DateTime(2026, 12, 1),
      );
      expect(out, isEmpty);
    });

    test('milestone without deadline produces no reminders', () {
      final out = planDeadlineReminders(
        goals: [goal()],
        milestones: [milestone(deadline: null)],
        now: DateTime(2026, 12, 1),
      );
      expect(out, isEmpty);
    });

    test('milestone of a soft-deleted goal produces no reminders', () {
      final out = planDeadlineReminders(
        goals: [goal(deletedAt: DateTime.utc(2026, 6))],
        milestones: [milestone(deadline: '2026-12-20')],
        now: DateTime(2026, 12, 1),
      );
      expect(out, isEmpty);
    });

    test('milestone whose goal is not in the list produces no reminders', () {
      final out = planDeadlineReminders(
        goals: const [],
        milestones: [milestone(goalId: 'ghost', deadline: '2026-12-20')],
        now: DateTime(2026, 12, 1),
      );
      expect(out, isEmpty);
    });

    test('deleted goal reminders are dropped, live goal reminders kept', () {
      final out = planDeadlineReminders(
        goals: [
          goal(id: 'dead', deadline: '2026-12-20', deletedAt: DateTime.utc(2026, 6)),
          goal(id: 'live', deadline: '2026-12-20'),
        ],
        milestones: const [],
        now: DateTime(2026, 12, 1),
      );
      expect(out.every((r) => r.itemId == 'live'), isTrue);
      expect(out.length, 2);
    });

    test('goal and milestone reminders with the same deadline do not collide',
        () {
      final out = planDeadlineReminders(
        goals: [goal(id: 'g1', deadline: '2026-12-20')],
        milestones: [milestone(id: 'm1', goalId: 'g1', deadline: '2026-12-20')],
        now: DateTime(2026, 12, 1),
      );
      expect(out.length, 4);
      expect(out.map((r) => r.id).toSet().length, 4);
    });
  });

  group('reminderId', () {
    test('is deterministic across calls', () {
      expect(reminderId(ReminderKind.goal, 'abc', 7),
          reminderId(ReminderKind.goal, 'abc', 7));
    });

    test('matches an independent FNV-1a reference (31-bit, top bit cleared)',
        () {
      for (final (kind, id, days) in [
        (ReminderKind.goal, 'abc', 7),
        (ReminderKind.goal, 'abc', 1),
        (ReminderKind.milestone, 'm-0001', 7),
        (ReminderKind.milestone, '', 1),
        (ReminderKind.goal, 'Ж-юникод', 7),
      ]) {
        expect(reminderId(kind, id, days), referenceId(kind, id, days),
            reason: '$kind/$id/$days');
      }
    });

    test('always fits in 31 bits (non-negative, below 2^31)', () {
      for (var i = 0; i < 5000; i++) {
        final v = reminderId(i.isEven ? ReminderKind.goal : ReminderKind.milestone,
            'item-$i', i.isEven ? 7 : 1);
        expect(v, greaterThanOrEqualTo(0));
        expect(v, lessThan(0x80000000));
      }
    });

    test('differs by kind for the same item and daysBefore', () {
      expect(reminderId(ReminderKind.goal, 'x', 7),
          isNot(reminderId(ReminderKind.milestone, 'x', 7)));
    });

    test('differs by daysBefore for the same kind and item', () {
      expect(reminderId(ReminderKind.goal, 'x', 7),
          isNot(reminderId(ReminderKind.goal, 'x', 1)));
    });

    test('planned ids equal reminderId(kind, itemId, daysBefore)', () {
      final out = planDeadlineReminders(
        goals: [goal(deadline: '2026-12-20')],
        milestones: [milestone(deadline: '2026-12-20')],
        now: DateTime(2026, 12, 1),
      );
      for (final r in out) {
        expect(r.id, reminderId(r.kind, r.itemId, r.daysBefore));
      }
    });

    test('ids are unique across many goals and milestones', () {
      final goals = [
        for (var i = 0; i < 200; i++)
          goal(id: 'goal-$i', deadline: '2030-06-15'),
      ];
      final milestones = [
        for (var i = 0; i < 200; i++)
          milestone(id: 'ms-$i', goalId: 'goal-$i', deadline: '2030-06-15'),
      ];
      final out = planDeadlineReminders(
        goals: goals,
        milestones: milestones,
        now: DateTime(2026, 1, 1),
      );
      expect(out.length, 800);
      expect(out.map((r) => r.id).toSet().length, out.length);
    });
  });
}
