import 'package:daily/features/work/domain/work_break.dart';
import 'package:daily/features/work/domain/work_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

/// Local wall-clock time on the week of Monday 2026-12-07.
/// [weekday] is 1 = Monday ... 7 = Sunday.
DateTime at(int weekday, int hour, [int minute = 0]) =>
    DateTime(2026, 12, 7 + (weekday - 1), hour, minute);

final _stamp = DateTime.utc(2026, 12, 7);

/// A break from [start] to [end] (null = still open). Local instants.
WorkBreak brk(String id, DateTime start, [DateTime? end, DateTime? deleted]) =>
    WorkBreak(
      id: id,
      dateKey: '2026-12-07',
      startAt: start,
      endAt: end,
      createdAt: _stamp,
      updatedAt: _stamp,
      deletedAt: deleted,
    );

/// Rule: on workdays the first 45 minutes away ARE the lunch and move nothing;
/// only away time beyond 45 minutes moves the leave time and is deducted.
void main() {
  group('awayBeyondLunch', () {
    test('workday: 0 away is 0', () {
      expect(awayBeyondLunch(Duration.zero, DateTime.monday), Duration.zero);
    });

    test('workday: 30m away is inside the lunch -> 0', () {
      expect(awayBeyondLunch(const Duration(minutes: 30), DateTime.monday),
          Duration.zero);
    });

    test('workday: exactly 45m away is the lunch -> 0 (boundary)', () {
      expect(awayBeyondLunch(const Duration(minutes: 45), DateTime.monday),
          Duration.zero);
      expect(awayBeyondLunch(const Duration(minutes: 45), DateTime.friday),
          Duration.zero);
    });

    test('workday: 46m away -> 1m beyond lunch (boundary)', () {
      expect(awayBeyondLunch(const Duration(minutes: 46), DateTime.monday),
          const Duration(minutes: 1));
    });

    test('workday: 60m away -> 15m beyond lunch', () {
      expect(awayBeyondLunch(const Duration(minutes: 60), DateTime.tuesday),
          const Duration(minutes: 15));
    });

    test('workday: 2h away -> 75m beyond lunch', () {
      expect(awayBeyondLunch(const Duration(hours: 2), DateTime.thursday),
          const Duration(minutes: 75));
    });

    test('workday: negative away is clamped to 0', () {
      expect(awayBeyondLunch(const Duration(minutes: -20), DateTime.monday),
          Duration.zero);
      expect(awayBeyondLunch(const Duration(minutes: -90), DateTime.monday),
          Duration.zero);
    });

    test('weekend: all away time counts (no lunch)', () {
      expect(awayBeyondLunch(const Duration(minutes: 30), DateTime.saturday),
          const Duration(minutes: 30));
      expect(awayBeyondLunch(const Duration(minutes: 45), DateTime.sunday),
          const Duration(minutes: 45));
      expect(awayBeyondLunch(const Duration(minutes: 46), DateTime.saturday),
          const Duration(minutes: 46));
    });

    test('weekend: 0 away is 0, negative away is clamped to 0', () {
      expect(awayBeyondLunch(Duration.zero, DateTime.saturday), Duration.zero);
      expect(awayBeyondLunch(const Duration(minutes: -10), DateTime.sunday),
          Duration.zero);
    });

    test('every workday treats 45m as exactly the lunch', () {
      for (var d = DateTime.monday; d <= DateTime.friday; d++) {
        expect(awayBeyondLunch(lunchBreak, d), Duration.zero, reason: 'weekday $d');
      }
    });
  });

  group('expectedLeaveWithBreaks', () {
    test('zero away equals expectedLeave', () {
      expect(expectedLeaveWithBreaks(at(1, 9), Duration.zero), expectedLeave(at(1, 9)));
    });

    test('Mon arrive 09:00, away 30m (inside lunch) -> leave 18:00', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: 30)),
          at(1, 18));
    });

    test('Mon arrive 09:00, away 45m (exactly lunch) -> leave 18:00', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: 45)),
          at(1, 18));
    });

    test('Mon arrive 09:00, away 46m -> leave 18:01', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: 46)),
          at(1, 18, 1));
    });

    test('Mon arrive 09:00, away 60m -> leave 18:15', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: 60)),
          at(1, 18, 15));
    });

    test('Fri arrive 09:00, away 30m (inside lunch) -> leave 16:45', () {
      expect(expectedLeaveWithBreaks(at(5, 9), const Duration(minutes: 30)),
          at(5, 16, 45));
    });

    test('Fri arrive 09:00, away 60m -> leave 17:00', () {
      expect(expectedLeaveWithBreaks(at(5, 9), const Duration(minutes: 60)),
          at(5, 17));
    });

    test('Mon arrive 08:37, away 1h -> leave 17:52 (base 17:37 + 15m)', () {
      expect(expectedLeaveWithBreaks(at(1, 8, 37), const Duration(hours: 1)),
          at(1, 17, 52));
    });

    test('Mon arrive 08:37, away 45m -> leave = expectedLeave 17:37', () {
      expect(expectedLeaveWithBreaks(at(1, 8, 37), const Duration(minutes: 45)),
          at(1, 17, 37));
    });

    test('negative away is treated as zero', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: -20)),
          at(1, 18));
    });

    test('weekend has no expected leave, even with away time', () {
      expect(expectedLeaveWithBreaks(at(6, 9), const Duration(minutes: 30)), isNull);
      expect(expectedLeaveWithBreaks(at(7, 9), const Duration(minutes: 30)), isNull);
    });

    test('year boundary: Thu 31 Dec 09:00 away 30m -> 18:00; Fri 1 Jan 09:00 away 1h -> 17:00',
        () {
      expect(
        expectedLeaveWithBreaks(DateTime(2026, 12, 31, 9), const Duration(minutes: 30)),
        DateTime(2026, 12, 31, 18),
      );
      expect(
        expectedLeaveWithBreaks(DateTime(2027, 1, 1, 9), const Duration(hours: 1)),
        DateTime(2027, 1, 1, 17),
      );
    });
  });

  group('netWorked with away', () {
    test('Mon 09:00-18:00 with 30m away (inside lunch) is exactly 8h15m (balance zero)', () {
      expect(
        netWorked(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(hours: 8, minutes: 15),
      );
      expect(
        balance(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 30)),
        Duration.zero,
      );
    });

    test('Mon 09:00-18:00 with 60m away is 8h00m (balance -15m)', () {
      expect(
        netWorked(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 60)),
        const Duration(hours: 8),
      );
      expect(
        balance(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 60)),
        const Duration(minutes: -15),
      );
    });

    test('Mon 09:00-18:15 with 60m away is exactly 8h15m (balance zero)', () {
      expect(
        balance(at(1, 9), at(1, 18, 15), DateTime.monday,
            away: const Duration(minutes: 60)),
        Duration.zero,
      );
    });

    test('Mon 09:00-18:00 with 45m away (boundary) is 8h15m, balance zero', () {
      expect(
        balance(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 45)),
        Duration.zero,
      );
    });

    test('Mon 09:00-18:01 with 46m away (boundary) is 8h15m, balance zero', () {
      expect(
        balance(at(1, 9), at(1, 18, 1), DateTime.monday,
            away: const Duration(minutes: 46)),
        Duration.zero,
      );
    });

    test('away beyond lunch is deducted on top of the lunch', () {
      // presence 9h - lunch 45m - extra 15m (60m away) = 8h00m
      expect(
        netWorked(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 60)),
        const Duration(hours: 8),
      );
    });

    test('Fri 09:00-16:45 with 15m away (inside lunch) is 7h00m (balance zero)', () {
      expect(
        balance(at(5, 9), at(5, 16, 45), DateTime.friday,
            away: const Duration(minutes: 15)),
        Duration.zero,
      );
    });

    test('Fri 09:00-17:00 with 60m away is balance zero (base 16:45 + 15m)', () {
      expect(
        balance(at(5, 9), at(5, 17), DateTime.friday,
            away: const Duration(minutes: 60)),
        Duration.zero,
      );
    });

    test('away larger than presence minus lunch clamps to zero, never negative', () {
      expect(
        netWorked(at(1, 9), at(1, 10), DateTime.monday, away: const Duration(hours: 2)),
        Duration.zero,
      );
    });

    test('weekend: away is deducted with no lunch', () {
      // Sat 10:00-12:00 presence 2h, away 30m -> 1h30m
      expect(
        netWorked(at(6, 10), at(6, 12), DateTime.saturday,
            away: const Duration(minutes: 30)),
        const Duration(hours: 1, minutes: 30),
      );
      // Sun 10:00-10:45 presence 45m, away 30m -> 15m (no lunch deduction)
      expect(
        netWorked(at(7, 10), at(7, 10, 45), DateTime.sunday,
            away: const Duration(minutes: 30)),
        const Duration(minutes: 15),
      );
    });

    test('weekend: away larger than presence clamps to zero', () {
      expect(
        netWorked(at(6, 10), at(6, 10, 20), DateTime.saturday,
            away: const Duration(minutes: 30)),
        Duration.zero,
      );
    });

    test('negative away has no effect on net (deduction never adds time)', () {
      expect(
        netWorked(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: -30)),
        const Duration(hours: 8, minutes: 15),
      );
    });

    test('default away (omitted) matches explicit Duration.zero', () {
      expect(netWorked(at(1, 9), at(1, 18), DateTime.monday),
          netWorked(at(1, 9), at(1, 18), DateTime.monday, away: Duration.zero));
    });
  });

  group('workedSoFar with away (live counter)', () {
    test('Mon 09:00 to 13:00 with 30m away (inside lunch) is 3h15m', () {
      // presence 4h - max(45m, 30m) = 3h15m
      expect(
        workedSoFar(at(1, 9), at(1, 13), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(hours: 3, minutes: 15),
      );
    });

    test('Mon 09:00 to 13:00 with 60m away is 3h00m', () {
      expect(
        workedSoFar(at(1, 9), at(1, 13), DateTime.monday,
            away: const Duration(minutes: 60)),
        const Duration(hours: 3),
      );
    });

    test('presence minus lunch while away stays inside the lunch', () {
      // 09:00-10:30 presence 90m - 45m = 45m
      expect(
        workedSoFar(at(1, 9), at(1, 10, 30), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(minutes: 45),
      );
      // 09:00-10:00 presence 60m - 45m = 15m
      expect(
        workedSoFar(at(1, 9), at(1, 10), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(minutes: 15),
      );
      // 09:00-09:50 presence 50m - 45m = 5m
      expect(
        workedSoFar(at(1, 9), at(1, 9, 50), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(minutes: 5),
      );
    });

    test('zero while presence is consumed by lunch plus away beyond it', () {
      // 09:00-10:00 presence 60m - max(45m, 60m) = 0
      expect(
        workedSoFar(at(1, 9), at(1, 10), DateTime.monday,
            away: const Duration(minutes: 60)),
        Duration.zero,
      );
      // 09:00-10:30 presence 90m - max(45m, 60m) = 30m
      expect(
        workedSoFar(at(1, 9), at(1, 10, 30), DateTime.monday,
            away: const Duration(minutes: 60)),
        const Duration(minutes: 30),
      );
    });
  });

  group('open break crossing 45 minutes (live)', () {
    // Arrive Mon 09:00, break opened at 12:00 and still open.
    final open = [brk('a', at(1, 12))];

    test('at 12:30 (30m away) leave is still 18:00 and worked is 2h45m', () {
      final away = awayTotal(open, at(1, 12, 30));
      expect(away, const Duration(minutes: 30));
      expect(expectedLeaveWithBreaks(at(1, 9), away), at(1, 18));
      expect(workedSoFar(at(1, 9), at(1, 12, 30), DateTime.monday, away: away),
          const Duration(hours: 2, minutes: 45));
    });

    test('at 12:45 (exactly 45m away) leave is still 18:00', () {
      final away = awayTotal(open, at(1, 12, 45));
      expect(away, const Duration(minutes: 45));
      expect(expectedLeaveWithBreaks(at(1, 9), away), at(1, 18));
    });

    test('at 12:50 (50m away) leave moves to 18:05 and worked is 3h00m', () {
      final away = awayTotal(open, at(1, 12, 50));
      expect(away, const Duration(minutes: 50));
      expect(expectedLeaveWithBreaks(at(1, 9), away), at(1, 18, 5));
      expect(workedSoFar(at(1, 9), at(1, 12, 50), DateTime.monday, away: away),
          const Duration(hours: 3));
    });

    test('at 13:00 (60m away) leave is 18:15', () {
      final away = awayTotal(open, at(1, 13));
      expect(expectedLeaveWithBreaks(at(1, 9), away), at(1, 18, 15));
    });

    test('lunch allowance is shared across breaks: 20m closed + 30m open = 50m beyond 45m', () {
      final breaks = [
        brk('a', at(1, 9, 10), at(1, 9, 30)), // 20m
        brk('b', at(1, 12)), // open, now 12:30 -> 30m
      ];
      final away = awayTotal(breaks, at(1, 12, 30));
      expect(away, const Duration(minutes: 50));
      expect(expectedLeaveWithBreaks(at(1, 9), away), at(1, 18, 5));
    });
  });

  group('awayTotal', () {
    test('empty list is zero', () {
      expect(awayTotal(const [], at(1, 12)), Duration.zero);
    });

    test('a closed break contributes its length', () {
      expect(
        awayTotal([brk('a', at(1, 9), at(1, 9, 10))], at(1, 12)),
        const Duration(minutes: 10),
      );
    });

    test('several breaks (closed and open) are summed', () {
      final breaks = [
        brk('a', at(1, 9, 10), at(1, 9, 20)), // 10m
        brk('b', at(1, 13), at(1, 13, 25)), // 25m
        brk('c', at(1, 15), null), // open, now 15:05 -> 5m
      ];
      expect(awayTotal(breaks, at(1, 15, 5)), const Duration(minutes: 40));
    });

    test('open break counts until now and grows with now', () {
      final open = [brk('a', at(1, 10))];
      expect(awayTotal(open, at(1, 10, 20)), const Duration(minutes: 20));
      expect(awayTotal(open, at(1, 11)), const Duration(hours: 1));
    });

    test('soft-deleted breaks are ignored, open or closed', () {
      final breaks = [
        brk('a', at(1, 9), at(1, 10), _stamp),
        brk('b', at(1, 11), null, _stamp),
      ];
      expect(awayTotal(breaks, at(1, 12)), Duration.zero);
    });

    test('a break with zero length contributes zero', () {
      expect(awayTotal([brk('a', at(1, 9), at(1, 9))], at(1, 12)), Duration.zero);
    });

    test('a break starting after now contributes zero (never negative)', () {
      expect(awayTotal([brk('a', at(1, 14))], at(1, 12)), Duration.zero);
    });

    test('closed break after now is not clamped to now (end is used as stored)', () {
      // Closed breaks use their stored end, which the repository keeps >= start.
      expect(
        awayTotal([brk('a', at(1, 9), at(1, 9, 30))], at(1, 9, 10)),
        const Duration(minutes: 30),
      );
    });
  });

  group('openBreakOf', () {
    test('null for an empty list', () {
      expect(openBreakOf(const []), isNull);
    });

    test('null when every break is closed', () {
      expect(openBreakOf([brk('a', at(1, 9), at(1, 9, 10))]), isNull);
    });

    test('returns the open break among closed ones', () {
      final open = brk('b', at(1, 11));
      final found = openBreakOf([brk('a', at(1, 9), at(1, 9, 10)), open]);
      expect(found?.id, 'b');
    });

    test('ignores a soft-deleted open break', () {
      expect(openBreakOf([brk('a', at(1, 11), null, _stamp)]), isNull);
    });
  });

  group('weekday coverage with away', () {
    test('Tue-Thu: arrive 09:00, away 45m (exactly lunch) -> leave 18:00', () {
      for (var d = DateTime.tuesday; d <= DateTime.thursday; d++) {
        expect(
          expectedLeaveWithBreaks(at(d, 9), const Duration(minutes: 45)),
          at(d, 18),
          reason: 'weekday $d',
        );
      }
    });

    test('Tue-Thu: arrive 09:00, away 60m -> leave 18:15', () {
      for (var d = DateTime.tuesday; d <= DateTime.thursday; d++) {
        expect(
          expectedLeaveWithBreaks(at(d, 9), const Duration(minutes: 60)),
          at(d, 18, 15),
          reason: 'weekday $d',
        );
      }
    });

    test('a full day with a 30m break balances to zero on every workday', () {
      // Arrive 09:00, one 30m break (inside lunch), leave at the adjusted time.
      for (var d = 1; d <= 5; d++) {
        final arrive = at(d, 9);
        const away = Duration(minutes: 30);
        final leave = expectedLeaveWithBreaks(arrive, away)!;
        expect(balance(arrive, leave, d, away: away), Duration.zero,
            reason: 'weekday $d');
      }
    });

    test('a full day with a 60m break balances to zero on every workday', () {
      for (var d = 1; d <= 5; d++) {
        final arrive = at(d, 9);
        const away = Duration(minutes: 60);
        final leave = expectedLeaveWithBreaks(arrive, away)!;
        expect(balance(arrive, leave, d, away: away), Duration.zero,
            reason: 'weekday $d');
      }
    });

    test('Monday: arrive 08:37, away 45m, leave = expected -> balance zero', () {
      final arrive = at(1, 8, 37);
      const away = Duration(minutes: 45);
      final leave = expectedLeaveWithBreaks(arrive, away)!;
      expect(balance(arrive, leave, DateTime.monday, away: away), Duration.zero);
    });

    test('Monday: arrive 08:37, away 1h, leave = expected -> balance zero', () {
      final arrive = at(1, 8, 37);
      const away = Duration(hours: 1);
      final leave = expectedLeaveWithBreaks(arrive, away)!;
      expect(leave, at(1, 17, 52));
      expect(balance(arrive, leave, DateTime.monday, away: away), Duration.zero);
    });
  });
}
