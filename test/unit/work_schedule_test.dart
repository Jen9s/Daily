import 'package:daily/features/work/domain/work_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

/// Local wall-clock time on the week of Monday 2026-12-07.
/// [weekday] is 1 = Monday ... 7 = Sunday.
DateTime at(int weekday, int hour, [int minute = 0]) =>
    DateTime(2026, 12, 7 + (weekday - 1), hour, minute);

void main() {
  test('test calendar anchor: 2026-12-07 is Monday, 12-04 Friday', () {
    expect(DateTime(2026, 12, 7).weekday, DateTime.monday);
    expect(DateTime(2026, 12, 4).weekday, DateTime.friday);
    expect(DateTime(2026, 12, 12).weekday, DateTime.saturday);
    expect(DateTime(2026, 12, 13).weekday, DateTime.sunday);
    expect(at(5, 9).weekday, DateTime.friday);
  });

  group('constants', () {
    test('lunch is 45 minutes', () {
      expect(lunchBreak, const Duration(minutes: 45));
    });
  });

  group('requiredWork (net)', () {
    test('Mon-Thu is 8h15m', () {
      for (var d = DateTime.monday; d <= DateTime.thursday; d++) {
        expect(requiredWork(d), const Duration(hours: 8, minutes: 15),
            reason: 'weekday $d');
      }
    });

    test('Friday is 7h00m', () {
      expect(requiredWork(DateTime.friday), const Duration(hours: 7));
    });

    test('Saturday and Sunday are zero', () {
      expect(requiredWork(DateTime.saturday), Duration.zero);
      expect(requiredWork(DateTime.sunday), Duration.zero);
    });

    test('isWorkday is true Mon-Fri and false on weekends', () {
      for (var d = 1; d <= 5; d++) {
        expect(isWorkday(d), isTrue, reason: 'weekday $d');
      }
      expect(isWorkday(DateTime.saturday), isFalse);
      expect(isWorkday(DateTime.sunday), isFalse);
    });
  });

  group('requiredPresence (lunch included)', () {
    test('Mon-Thu is 9h00m', () {
      for (var d = DateTime.monday; d <= DateTime.thursday; d++) {
        expect(requiredPresence(d), const Duration(hours: 9), reason: 'weekday $d');
      }
    });

    test('Friday is 7h45m', () {
      expect(requiredPresence(DateTime.friday),
          const Duration(hours: 7, minutes: 45));
    });

    test('weekends are zero', () {
      expect(requiredPresence(DateTime.saturday), Duration.zero);
      expect(requiredPresence(DateTime.sunday), Duration.zero);
    });

    test('presence minus required net equals lunch on every workday', () {
      for (var d = 1; d <= 5; d++) {
        expect(requiredPresence(d) - requiredWork(d), lunchBreak, reason: 'weekday $d');
      }
    });
  });

  group('expectedLeave', () {
    test('arrive 09:00 Monday -> leave 18:00', () {
      expect(expectedLeave(at(1, 9)), at(1, 18));
    });

    test('arrive 09:00 Thursday -> leave 18:00', () {
      expect(expectedLeave(at(4, 9)), at(4, 18));
    });

    test('arrive 09:00 Friday -> leave 16:45', () {
      expect(expectedLeave(at(5, 9)), at(5, 16, 45));
    });

    test('arrive 08:37 Monday -> leave 17:37', () {
      expect(expectedLeave(at(1, 8, 37)), at(1, 17, 37));
    });

    test('arrive 08:37 Friday -> leave 16:22', () {
      expect(expectedLeave(at(5, 8, 37)), at(5, 16, 22));
    });

    test('weekend arrival has no expected leave time', () {
      expect(expectedLeave(at(6, 9)), isNull);
      expect(expectedLeave(at(7, 9)), isNull);
    });

    test('crossing midnight (late arrival) still adds presence', () {
      // Arrive 23:30 Monday, leave 08:30 Tuesday.
      expect(expectedLeave(at(1, 23, 30)), at(2, 8, 30));
    });

    test('month and year boundary: arrival on Thursday 2026-12-31 rolls over',
        () {
      final thu31 = DateTime(2026, 12, 31, 9);
      expect(thu31.weekday, DateTime.thursday);
      expect(expectedLeave(thu31), DateTime(2026, 12, 31, 18));
      final fri1 = DateTime(2027, 1, 1, 9);
      expect(fri1.weekday, DateTime.friday);
      expect(expectedLeave(fri1), DateTime(2027, 1, 1, 16, 45));
    });
  });

  group('netWorked', () {
    test('Mon 09:00-18:00 is 8h15m (9h presence minus 45m lunch)', () {
      expect(netWorked(at(1, 9), at(1, 18), DateTime.monday),
          const Duration(hours: 8, minutes: 15));
    });

    test('Fri 09:00-16:45 is 7h00m', () {
      expect(netWorked(at(5, 9), at(5, 16, 45), DateTime.friday),
          const Duration(hours: 7));
    });

    test('Saturday has no lunch deduction: 10:00-12:00 is 2h', () {
      expect(netWorked(at(6, 10), at(6, 12), DateTime.saturday),
          const Duration(hours: 2));
    });

    test('Sunday has no lunch deduction: 10:00-10:45 is 45m', () {
      expect(netWorked(at(7, 10), at(7, 10, 45), DateTime.sunday),
          const Duration(minutes: 45));
    });

    test('workday presence shorter than lunch clamps to zero, not negative', () {
      expect(netWorked(at(1, 9), at(1, 9, 30), DateTime.monday), Duration.zero);
      expect(netWorked(at(1, 9), at(1, 9, 45), DateTime.monday), Duration.zero);
    });

    test('presence one minute over lunch is one minute net', () {
      expect(netWorked(at(1, 9), at(1, 9, 46), DateTime.monday),
          const Duration(minutes: 1));
    });

    test('left before arrived clamps presence to zero on workdays', () {
      expect(netWorked(at(1, 10), at(1, 9), DateTime.monday), Duration.zero);
    });

    test('left before arrived clamps to zero on weekends too', () {
      expect(netWorked(at(6, 10), at(6, 9), DateTime.saturday), Duration.zero);
    });

    test('arrived == left is zero on every weekday', () {
      for (var d = 1; d <= 7; d++) {
        expect(netWorked(at(d, 9), at(d, 9), d), Duration.zero, reason: 'weekday $d');
      }
    });

    test('a day spanning midnight is measured as elapsed time', () {
      // Mon 23:00 -> Tue 08:00 = 9h presence on a Monday -> 8h15m net.
      expect(netWorked(at(1, 23), at(2, 8), DateTime.monday),
          const Duration(hours: 8, minutes: 15));
    });
  });

  group('balance (net worked minus required net)', () {
    test('exact day is zero', () {
      expect(balance(at(1, 9), at(1, 18), DateTime.monday), Duration.zero);
      expect(balance(at(5, 9), at(5, 16, 45), DateTime.friday), Duration.zero);
    });

    test('Monday staying until 19:00 is +1h00m overtime (10h presence - 45m)', () {
      // Presence 10h00 - lunch 0h45 = 9h15 net; minus 8h15 required = +1h00.
      expect(balance(at(1, 9), at(1, 19), DateTime.monday),
          const Duration(hours: 1));
    });

    test('Monday staying until 19:30 is +1h30m overtime', () {
      expect(balance(at(1, 9), at(1, 19, 30), DateTime.monday),
          const Duration(hours: 1, minutes: 30));
    });

    test('Monday leaving at 17:00 is -1h00m undertime', () {
      expect(balance(at(1, 9), at(1, 17), DateTime.monday),
          const Duration(hours: -1));
    });

    test('Friday leaving at 15:45 is -1h00m', () {
      expect(balance(at(5, 9), at(5, 15, 45), DateTime.friday),
          const Duration(hours: -1));
    });

    test('Saturday work is pure overtime (no required work)', () {
      expect(balance(at(6, 10), at(6, 12), DateTime.saturday),
          const Duration(hours: 2));
    });

    test('a short workday below lunch is the full required amount negative', () {
      // Presence 20m -> net 0 -> balance = -required.
      expect(balance(at(1, 9), at(1, 9, 20), DateTime.monday),
          -const Duration(hours: 8, minutes: 15));
    });

    test('arrive 08:37 Monday, expectedLeave gives exact zero balance', () {
      final arrive = at(1, 8, 37);
      final leave = expectedLeave(arrive)!;
      expect(balance(arrive, leave, DateTime.monday), Duration.zero);
    });

    test('arrive 08:37 Friday, expectedLeave gives exact zero balance', () {
      final arrive = at(5, 8, 37);
      final leave = expectedLeave(arrive)!;
      expect(balance(arrive, leave, DateTime.friday), Duration.zero);
    });
  });

  group('workedSoFar (live counter)', () {
    test('equals netWorked at the given instant', () {
      expect(workedSoFar(at(1, 9), at(1, 13), DateTime.monday),
          const Duration(hours: 3, minutes: 15));
    });

    test('is zero while still inside the lunch allowance', () {
      expect(workedSoFar(at(1, 9), at(1, 9, 20), DateTime.monday), Duration.zero);
    });

    test('before arrival is zero, never negative', () {
      expect(workedSoFar(at(1, 9), at(1, 8), DateTime.monday), Duration.zero);
    });

    test('on a weekend counts without lunch deduction', () {
      expect(workedSoFar(at(7, 9), at(7, 9, 30), DateTime.sunday),
          const Duration(minutes: 30));
    });
  });
}
