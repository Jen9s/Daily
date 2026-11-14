import 'package:daily/core/utils/date_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('toDateKey', () {
    test('zero-pads month and day', () {
      expect(toDateKey(DateTime(2024, 1, 5, 12)), '2024-01-05');
      expect(toDateKey(DateTime(2024, 11, 14, 9)), '2024-11-14');
    });

    test('keeps the same day at midnight and 23:59:59', () {
      expect(toDateKey(DateTime(2024, 3, 10, 0, 0, 0)), '2024-03-10');
      expect(toDateKey(DateTime(2024, 3, 10, 23, 59, 59)), '2024-03-10');
    });

    test('handles year boundary', () {
      expect(toDateKey(DateTime(2024, 12, 31, 23, 59)), '2024-12-31');
      expect(toDateKey(DateTime(2025, 1, 1, 0, 0)), '2025-01-01');
    });

    test('pads a year below 1000 to four digits', () {
      expect(toDateKey(DateTime(999, 1, 2)), '0999-01-02');
    });
  });

  group('fromDateKey', () {
    test('returns local midnight for a valid key', () {
      final d = fromDateKey('2024-07-09');
      expect(d, isNotNull);
      expect([d!.year, d.month, d.day, d.hour, d.minute], [2024, 7, 9, 0, 0]);
      expect(d.isUtc, isFalse);
    });

    test('rejects impossible and malformed keys', () {
      const bad = [
        '2023-02-29',
        '2024-04-31',
        '2024-13-01',
        '2024-00-10',
        '2024-1-05',
        '2024-01-05T00:00',
        '',
        'abc',
        ' 2024-01-05',
        '2024-01-05 ',
        '20240105',
      ];
      for (final k in bad) {
        expect(fromDateKey(k), isNull, reason: 'fromDateKey("$k")');
      }
    });

    test('accepts leap day 2024-02-29 and rejects 2100-02-29', () {
      expect(fromDateKey('2024-02-29')?.day, 29);
      expect(fromDateKey('2100-02-29'), isNull);
      expect(fromDateKey('2000-02-29')?.day, 29);
    });

    test('round-trips through toDateKey', () {
      for (final k in ['2024-02-29', '2023-12-31', '2025-01-01', '1999-09-09']) {
        expect(toDateKey(fromDateKey(k)!), k);
      }
    });
  });

  group('addDays', () {
    test('crosses month, year and leap-day boundaries', () {
      expect(toDateKey(addDays(DateTime(2024, 1, 31), 1)), '2024-02-01');
      expect(toDateKey(addDays(DateTime(2024, 12, 31), 1)), '2025-01-01');
      expect(toDateKey(addDays(DateTime(2024, 3, 1), -1)), '2024-02-29');
      expect(toDateKey(addDays(DateTime(2023, 3, 1), -1)), '2023-02-28');
      expect(toDateKey(addDays(DateTime(2024, 5, 10), 0)), '2024-05-10');
    });

    test('returns local midnight and does not mutate input', () {
      final d = DateTime(2024, 1, 31, 15, 30);
      final r = addDays(d, 1);
      expect(toDateKey(d), '2024-01-31');
      expect(d.hour, 15);
      expect(toDateKey(r), '2024-02-01');
      expect(r.hour, 0);
      expect(r.minute, 0);
    });

    test('negative and large offsets', () {
      expect(toDateKey(addDays(DateTime(2024, 1, 1), -366)), '2022-12-31');
      expect(toDateKey(addDays(DateTime(2024, 1, 1), 366)), '2025-01-01');
    });

    test('keeps the calendar day across a DST switch (Mar 10 2024 US)', () {
      final r = addDays(DateTime(2024, 3, 9), 1);
      expect(toDateKey(r), '2024-03-10');
      expect(toDateKey(addDays(DateTime(2024, 3, 9), 2)), '2024-03-11');
    });
  });

  group('dayDiff', () {
    test('counts calendar days', () {
      expect(dayDiff(DateTime(2024, 1, 1), DateTime(2024, 3, 1)), 60);
      expect(dayDiff(DateTime(2024, 3, 1), DateTime(2024, 1, 1)), -60);
      expect(dayDiff(DateTime(2024, 5, 10), DateTime(2024, 5, 10)), 0);
    });

    test('is not affected by DST changes (US Mar 10 and EU Oct 27 2024)', () {
      expect(dayDiff(DateTime(2024, 3, 9), DateTime(2024, 3, 11)), 2);
      expect(dayDiff(DateTime(2024, 10, 27), DateTime(2024, 10, 29)), 2);
    });

    test('ignores time of day', () {
      expect(
        dayDiff(DateTime(2024, 1, 1, 23, 59), DateTime(2024, 1, 2, 0, 1)),
        1,
      );
    });

    test('is correct across a non-leap February', () {
      expect(dayDiff(DateTime(2023, 2, 28), DateTime(2023, 3, 1)), 1);
      expect(dayDiff(DateTime(2024, 2, 28), DateTime(2024, 3, 1)), 2);
    });
  });

  group('startOfWeek (Monday-first)', () {
    test('returns the Monday on or before the date', () {
      // 2024-01-01 is a Monday.
      expect(toDateKey(startOfWeek(DateTime(2024, 1, 1))), '2024-01-01');
      expect(toDateKey(startOfWeek(DateTime(2024, 1, 3))), '2024-01-01');
      expect(toDateKey(startOfWeek(DateTime(2024, 1, 7))), '2024-01-01');
      expect(toDateKey(startOfWeek(DateTime(2024, 1, 8))), '2024-01-08');
    });

    test('Sunday maps to the Monday six days earlier', () {
      expect(toDateKey(startOfWeek(DateTime(2024, 1, 7, 22))), '2024-01-01');
    });

    test('crosses the year boundary', () {
      // 2025-01-01 is a Wednesday, Monday of that week is 2024-12-30.
      expect(toDateKey(startOfWeek(DateTime(2025, 1, 1))), '2024-12-30');
    });

    test('result is always a Monday at local midnight', () {
      for (var i = 0; i < 400; i++) {
        final d = addDays(DateTime(2024, 1, 1), i);
        final s = startOfWeek(d);
        expect(s.weekday, DateTime.monday, reason: toDateKey(d));
        expect(s.hour, 0);
        expect(dayDiff(s, d), inInclusiveRange(0, 6));
      }
    });
  });

  group('monthGrid', () {
    test('is 42 consecutive days starting on a Monday', () {
      for (final ym in [
        [2024, 1],
        [2024, 2],
        [2026, 2],
        [2021, 2],
        [2024, 9],
        [2025, 12],
      ]) {
        final g = monthGrid(ym[0], ym[1]);
        expect(g.length, 42);
        expect(g.first.weekday, DateTime.monday);
        for (var i = 1; i < 42; i++) {
          expect(toDateKey(g[i]), toDateKey(addDays(g[i - 1], 1)));
        }
      }
    });

    test('specific first and last cells', () {
      // Jan 2024 starts on Monday.
      final jan24 = monthGrid(2024, 1);
      expect(toDateKey(jan24.first), '2024-01-01');
      expect(toDateKey(jan24.last), '2024-02-11');
      // Feb 2026 starts on Sunday, so the grid starts on Mon 2026-01-26.
      expect(toDateKey(monthGrid(2026, 2).first), '2026-01-26');
      // Feb 2024 starts Thursday.
      expect(toDateKey(monthGrid(2024, 2).first), '2024-01-29');
    });

    test('contains every day of the month exactly once', () {
      for (final c in [
        [2023, 2, 28],
        [2024, 2, 29],
        [2024, 1, 31],
        [2024, 4, 30],
        [2024, 12, 31],
      ]) {
        final g = monthGrid(c[0], c[1]);
        final prefix =
            '${c[0]}-${c[1].toString().padLeft(2, '0')}-';
        final inMonth = g.where((d) => toDateKey(d).startsWith(prefix));
        expect(inMonth.length, c[2], reason: prefix);
      }
    });

    test('December grid does not break at the year boundary', () {
      final g = monthGrid(2025, 12);
      expect(g.length, 42);
      expect(toDateKey(g.last).startsWith('2026-01'), isTrue);
    });
  });

  group('daysInMonth and isLeap', () {
    test('daysInMonth handles leap years and month lengths', () {
      expect(daysInMonth(2024, 2), 29);
      expect(daysInMonth(2023, 2), 28);
      expect(daysInMonth(2000, 2), 29);
      expect(daysInMonth(1900, 2), 28);
      expect(daysInMonth(2024, 1), 31);
      expect(daysInMonth(2024, 4), 30);
      expect(daysInMonth(2024, 12), 31);
      expect(daysInMonth(2024, 11), 30);
    });

    test('isLeap follows Gregorian rules', () {
      expect(isLeap(2000), isTrue);
      expect(isLeap(1900), isFalse);
      expect(isLeap(2024), isTrue);
      expect(isLeap(2023), isFalse);
      expect(isLeap(2100), isFalse);
      expect(isLeap(2400), isTrue);
    });
  });
}
