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

void main() {
  group('expectedLeaveWithBreaks', () {
    test('zero away equals expectedLeave', () {
      expect(expectedLeaveWithBreaks(at(1, 9), Duration.zero), expectedLeave(at(1, 9)));
    });

    test('Mon arrive 09:00, away 30m -> leave 18:30', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: 30)),
          at(1, 18, 30));
    });

    test('Fri arrive 09:00, away 15m -> leave 17:00', () {
      expect(expectedLeaveWithBreaks(at(5, 9), const Duration(minutes: 15)),
          at(5, 17));
    });

    test('Mon arrive 08:37, away 1h -> leave 18:37', () {
      expect(expectedLeaveWithBreaks(at(1, 8, 37), const Duration(hours: 1)),
          at(1, 18, 37));
    });

    test('negative away is treated as zero', () {
      expect(expectedLeaveWithBreaks(at(1, 9), const Duration(minutes: -20)),
          at(1, 18));
    });

    test('weekend has no expected leave, even with away time', () {
      expect(expectedLeaveWithBreaks(at(6, 9), const Duration(minutes: 30)), isNull);
      expect(expectedLeaveWithBreaks(at(7, 9), const Duration(minutes: 30)), isNull);
    });

    test('year boundary: Thu 31 Dec 09:00 away 30m -> 18:30; Fri 1 Jan 09:00 away 1h -> 17:45',
        () {
      expect(
        expectedLeaveWithBreaks(DateTime(2026, 12, 31, 9), const Duration(minutes: 30)),
        DateTime(2026, 12, 31, 18, 30),
      );
      expect(
        expectedLeaveWithBreaks(DateTime(2027, 1, 1, 9), const Duration(hours: 1)),
        DateTime(2027, 1, 1, 17, 45),
      );
    });
  });

  group('netWorked with away', () {
    test('Mon 09:00-18:30 with 30m away is exactly 8h15m (balance zero)', () {
      expect(
        netWorked(at(1, 9), at(1, 18, 30), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(hours: 8, minutes: 15),
      );
      expect(
        balance(at(1, 9), at(1, 18, 30), DateTime.monday,
            away: const Duration(minutes: 30)),
        Duration.zero,
      );
    });

    test('Mon 09:00-18:00 with 30m away is 7h45m (balance -30m)', () {
      expect(
        balance(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(minutes: -30),
      );
    });

    test('away is deducted on top of lunch, not instead of it', () {
      // presence 9h - lunch 45m - away 30m = 7h45m
      expect(
        netWorked(at(1, 9), at(1, 18), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(hours: 7, minutes: 45),
      );
    });

    test('Fri 09:00-17:00 with 15m away is 7h00m (balance zero)', () {
      expect(
        balance(at(5, 9), at(5, 17), DateTime.friday,
            away: const Duration(minutes: 15)),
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
    test('Mon 09:00 to 13:00 with 30m away is 2h45m', () {
      expect(
        workedSoFar(at(1, 9), at(1, 13), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(hours: 2, minutes: 45),
      );
    });

    test('still zero while presence minus lunch is consumed by away', () {
      // 09:00-10:30 presence 90m - lunch 45m - away 30m = 15m
      expect(
        workedSoFar(at(1, 9), at(1, 10, 30), DateTime.monday,
            away: const Duration(minutes: 30)),
        const Duration(minutes: 15),
      );
      // 09:00-10:00 presence 60m - 45m - 30m = -15m -> 0
      expect(
        workedSoFar(at(1, 9), at(1, 10), DateTime.monday,
            away: const Duration(minutes: 30)),
        Duration.zero,
      );
      expect(
        workedSoFar(at(1, 9), at(1, 9, 50), DateTime.monday,
            away: const Duration(minutes: 30)),
        Duration.zero,
      );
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
    test('Tue-Thu: arrive 09:00, away 45m -> leave 18:45', () {
      for (var d = DateTime.tuesday; d <= DateTime.thursday; d++) {
        expect(
          expectedLeaveWithBreaks(at(d, 9), const Duration(minutes: 45)),
          at(d, 18, 45),
          reason: 'weekday $d',
        );
      }
    });

    test('a full day with a break balances to zero on every workday', () {
      // Arrive 09:00, one 30m break, leave at the adjusted time: balance zero.
      for (var d = 1; d <= 5; d++) {
        final arrive = at(d, 9);
        const away = Duration(minutes: 30);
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
  });
}
