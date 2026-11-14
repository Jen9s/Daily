import 'package:daily/features/habits/domain/habit.dart';
import 'package:daily/features/habits/domain/habit_logic.dart';
import 'package:flutter_test/flutter_test.dart';

final _t = DateTime.utc(2024, 1, 1);

Habit habit({
  String id = 'h1',
  ScheduleType type = ScheduleType.daily,
  List<int> weekdays = const [],
  DateTime? deletedAt,
}) {
  return Habit(
    id: id,
    name: 'Read',
    icon: 'x',
    scheduleType: type,
    weekdays: weekdays,
    sortOrder: 0,
    createdAt: _t,
    updatedAt: _t,
    deletedAt: deletedAt,
  );
}

Habit weekdayHabit(List<int> days) =>
    habit(type: ScheduleType.weekdays, weekdays: days);

List<HabitLog> logsFor(String habitId, List<String> keys) => [
      for (var i = 0; i < keys.length; i++)
        HabitLog(
          id: '$habitId-$i-${keys[i]}',
          habitId: habitId,
          dateKey: keys[i],
          createdAt: _t,
          updatedAt: _t,
        ),
    ];

void main() {
  group('isDue', () {
    test('daily habit is due every day', () {
      final h = habit();
      expect(isDue(h, '2024-01-01'), isTrue); // Mon
      expect(isDue(h, '2024-01-07'), isTrue); // Sun
    });

    test('weekdays use 1 = Monday ... 7 = Sunday', () {
      final h = weekdayHabit([1, 3, 5]);
      expect(isDue(h, '2024-01-01'), isTrue, reason: 'Mon');
      expect(isDue(h, '2024-01-02'), isFalse, reason: 'Tue');
      expect(isDue(h, '2024-01-03'), isTrue, reason: 'Wed');
      expect(isDue(h, '2024-01-05'), isTrue, reason: 'Fri');
      expect(isDue(h, '2024-01-06'), isFalse, reason: 'Sat');
      expect(isDue(h, '2024-01-07'), isFalse, reason: 'Sun');
    });

    test('Sunday (7) is due when selected, and 0 is not a weekday', () {
      expect(isDue(weekdayHabit([7]), '2024-01-07'), isTrue);
      expect(isDue(weekdayHabit([7]), '2024-01-01'), isFalse);
      // 0 is outside the 1..7 convention and must never match.
      expect(isDue(weekdayHabit([0]), '2024-01-07'), isFalse);
    });

    test('empty weekday list means never due', () {
      expect(isDue(weekdayHabit(const []), '2024-01-01'), isFalse);
    });

    test('invalid date key on a weekday habit is not due', () {
      expect(isDue(weekdayHabit([1, 2, 3, 4, 5, 6, 7]), '2024-02-30'), isFalse);
    });

    test('leap day weekday is correct (2024-02-29 is a Thursday)', () {
      expect(isDue(weekdayHabit([4]), '2024-02-29'), isTrue);
    });
  });

  group('currentStreak', () {
    test('counts today when done', () {
      final logs = logsFor('h1', ['2024-03-10', '2024-03-09', '2024-03-08', '2024-03-06']);
      expect(currentStreak(habit(), logs, '2024-03-10'), 3);
    });

    test('keeps the streak when today is not done yet', () {
      final logs = logsFor('h1', ['2024-03-09', '2024-03-08', '2024-03-07']);
      expect(currentStreak(habit(), logs, '2024-03-10'), 3);
    });

    test('is 0 when today and yesterday are both not done', () {
      final logs = logsFor('h1', ['2024-03-08', '2024-03-07']);
      expect(currentStreak(habit(), logs, '2024-03-10'), 0);
      expect(currentStreak(habit(), const [], '2024-03-10'), 0);
    });

    test('ignores other habits and soft-deleted logs', () {
      expect(
        currentStreak(habit(), logsFor('h2', ['2024-03-10', '2024-03-09']),
            '2024-03-10'),
        0,
      );
      final logs = logsFor('h1', ['2024-03-10', '2024-03-09']);
      final deleted = HabitLog(
        id: 'x',
        habitId: 'h1',
        dateKey: '2024-03-10',
        createdAt: _t,
        updatedAt: _t,
        deletedAt: DateTime.utc(2024, 3, 10, 12),
      );
      final withDeleted = [deleted, logs[1]];
      expect(currentStreak(habit(), withDeleted, '2024-03-10'), 1);
    });

    test('streak spans month and year boundaries', () {
      final logs = logsFor('h1', ['2024-12-31', '2025-01-01', '2025-01-02']);
      expect(currentStreak(habit(), logs, '2025-01-02'), 3);
    });

    test('streak spans a leap day', () {
      final logs = logsFor('h1', ['2024-02-28', '2024-02-29', '2024-03-01']);
      expect(currentStreak(habit(), logs, '2024-03-01'), 3);
    });

    test('weekday: non-due days neither count nor break it', () {
      final h = weekdayHabit([1, 3, 5]);
      // Fri 5, Wed 3, Mon 1 done; Tue and Thu are not due.
      expect(
        currentStreak(h, logsFor('h1', ['2024-01-05', '2024-01-03', '2024-01-01']),
            '2024-01-05'),
        3,
      );
    });

    test('weekday: today not due (Sat) does not break the streak', () {
      final h = weekdayHabit([1, 3, 5]);
      expect(
        currentStreak(h, logsFor('h1', ['2024-01-05', '2024-01-03', '2024-01-01']),
            '2024-01-06'),
        3,
      );
    });

    test('weekday: a missed due day breaks the streak', () {
      final h = weekdayHabit([1, 3, 5]);
      expect(
        currentStreak(h, logsFor('h1', ['2024-01-05', '2024-01-01']),
            '2024-01-05'),
        1,
      );
    });

    test('weekday: due but not done today keeps the previous streak', () {
      final h = weekdayHabit([1, 3, 5]);
      expect(
        currentStreak(h, logsFor('h1', ['2024-01-03', '2024-01-01']),
            '2024-01-05'),
        2,
      );
    });

    test('invalid today key returns 0', () {
      expect(currentStreak(habit(), logsFor('h1', ['2024-01-01']), 'bad'), 0);
    });

    test('a long run is capped by the 3660-day scan window (documented limit)',
        () {
      // Not a behavioural requirement; just pins that a 10-year streak works.
      final keys = <String>[];
      var d = DateTime.utc(2014, 1, 1);
      final end = DateTime.utc(2024, 1, 1);
      while (!d.isAfter(end)) {
        keys.add(
            '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
        d = d.add(const Duration(days: 1));
      }
      expect(currentStreak(habit(), logsFor('h1', keys), '2024-01-01'),
          greaterThan(3650));
    });
  });

  group('bestStreak', () {
    test('finds the longest run of consecutive days', () {
      final keys = [
        '2024-01-01',
        '2024-01-02',
        '2024-01-03',
        '2024-01-05',
        '2024-01-06',
        '2024-01-07',
        '2024-01-08',
        '2024-01-09',
      ];
      expect(bestStreak(habit(), logsFor('h1', keys)), 5);
    });

    test('is 0 with no logs or only other habits logged', () {
      expect(bestStreak(habit(), const []), 0);
      expect(bestStreak(habit(), logsFor('h2', ['2024-01-01'])), 0);
    });

    test('weekday habit skips non-due days and resets on a gap', () {
      final h = weekdayHabit([1, 3, 5]);
      // Mon 1, Wed 3, Fri 5, Mon 8 done (run 4); Wed 10 missed; Fri 12 done.
      expect(
        bestStreak(h, logsFor('h1', [
          '2024-01-01',
          '2024-01-03',
          '2024-01-05',
          '2024-01-08',
          '2024-01-12',
        ])),
        4,
      );
    });

    test('weekend-only logs on a weekday habit are not a run', () {
      final h = weekdayHabit([1, 3, 5]);
      expect(bestStreak(h, logsFor('h1', ['2024-01-06', '2024-01-07'])), 0);
    });

    test('ignores soft-deleted logs', () {
      final logs = [
        HabitLog(
            id: 'a',
            habitId: 'h1',
            dateKey: '2024-01-01',
            createdAt: _t,
            updatedAt: _t,
            deletedAt: DateTime.utc(2024, 1, 2)),
        HabitLog(
            id: 'b',
            habitId: 'h1',
            dateKey: '2024-01-02',
            createdAt: _t,
            updatedAt: _t),
      ];
      expect(bestStreak(habit(), logs), 1);
    });

    test('duplicate logs on the same day count once', () {
      final logs = logsFor('h1', ['2024-01-01', '2024-01-01', '2024-01-02']);
      expect(bestStreak(habit(), logs), 2);
    });
  });

  group('completionRate', () {
    test('counts missed due days; today is excluded while pending', () {
      // Window: Mar 4..Mar 10 (7 days). Mar 9 missed.
      final logs = logsFor('h1', [
        '2024-03-04',
        '2024-03-05',
        '2024-03-06',
        '2024-03-07',
        '2024-03-08',
        '2024-03-10',
      ]);
      expect(completionRate(habit(), logs, 7, '2024-03-10'), 86); // 6/7
    });

    test('today pending: 5 of 6 due days', () {
      final logs = logsFor('h1', [
        '2024-03-04',
        '2024-03-05',
        '2024-03-06',
        '2024-03-07',
        '2024-03-08',
      ]);
      expect(completionRate(habit(), logs, 7, '2024-03-10'), 83);
    });

    test('is 0 with no due days or zero-length window', () {
      final sundayOnly = weekdayHabit([7]);
      expect(completionRate(sundayOnly, const [], 2, '2024-01-03'), 0);
      expect(completionRate(habit(), const [], 0, '2024-01-03'), 0);
      expect(completionRate(habit(), const [], -3, '2024-01-03'), 0);
    });

    test('100 when every due day is done', () {
      final logs = logsFor('h1', ['2024-03-08', '2024-03-09', '2024-03-10']);
      expect(completionRate(habit(), logs, 3, '2024-03-10'), 100);
    });

    test('0 when there are due days and none done', () {
      expect(completionRate(habit(), const [], 7, '2024-03-10'), 0);
    });

    test('window across a month boundary and a leap day', () {
      final logs = logsFor('h1', ['2024-02-29', '2024-03-01']);
      // Window: Feb 27..Mar 1 (4 days), today Mar 1 done, Feb 27/28 missed.
      expect(completionRate(habit(), logs, 4, '2024-03-01'), 50);
    });

    test('rounds to nearest integer percent (2/3 -> 67)', () {
      // Window Mar 8..10: Mar 10 done, Mar 9 missed, Mar 8 done -> 2 of 3.
      final logs = logsFor('h1', ['2024-03-08', '2024-03-10']);
      expect(completionRate(habit(), logs, 3, '2024-03-10'), 67);
    });

    test('result is within 0..100 for a daily habit with extra logs', () {
      final logs = logsFor('h1', [
        for (var i = 0; i < 10; i++) '2024-03-${(i + 1).toString().padLeft(2, '0')}',
      ]);
      final v = completionRate(habit(), logs, 5, '2024-03-10');
      expect(v, inInclusiveRange(0, 100));
      expect(v, 100);
    });
  });
}
