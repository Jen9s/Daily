import 'package:daily/features/calendar/domain/event.dart';
import 'package:daily/features/calendar/domain/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

final _created = DateTime.utc(2024, 1, 1);

Event ev({
  String id = 'e',
  String title = 'T',
  String date = '2024-05-10',
  String? time,
  RepeatRule repeat = RepeatRule.none,
  DateTime? deletedAt,
  EventType type = EventType.event,
}) {
  return Event(
    id: id,
    title: title,
    type: type,
    date: date,
    time: time,
    repeat: repeat,
    createdAt: _created,
    updatedAt: _created,
    deletedAt: deletedAt,
  );
}

List<String> keys(List<Event> events, String from, String to) =>
    occurrencesInRange(events, from, to).map((o) => o.dateKey).toList();

void main() {
  group('single (none)', () {
    test('appears once, only inside the range', () {
      final e = ev(date: '2024-05-10');
      expect(keys([e], '2024-05-01', '2024-05-31'), ['2024-05-10']);
      expect(keys([e], '2024-06-01', '2024-06-30'), isEmpty);
      expect(keys([e], '2024-04-01', '2024-05-09'), isEmpty);
    });

    test('range boundaries are inclusive', () {
      expect(keys([ev(date: '2024-05-01')], '2024-05-01', '2024-05-01'),
          ['2024-05-01']);
      expect(keys([ev(date: '2024-05-31')], '2024-05-01', '2024-05-31'),
          ['2024-05-31']);
    });
  });

  group('daily', () {
    test('repeats every day across a month end', () {
      final e = ev(date: '2024-01-30', repeat: RepeatRule.daily);
      expect(keys([e], '2024-02-01', '2024-02-03'),
          ['2024-02-01', '2024-02-02', '2024-02-03']);
    });

    test('crosses a leap day', () {
      final e = ev(date: '2024-02-28', repeat: RepeatRule.daily);
      expect(keys([e], '2024-02-28', '2024-03-01'),
          ['2024-02-28', '2024-02-29', '2024-03-01']);
    });

    test('a full leap year gives 366 occurrences; a common year 365', () {
      final e = ev(date: '2023-01-01', repeat: RepeatRule.daily);
      expect(keys([e], '2024-01-01', '2024-12-31').length, 366);
      expect(keys([e], '2023-01-01', '2023-12-31').length, 365);
    });

    test('single day range on a daily series', () {
      final e = ev(date: '2024-05-01', repeat: RepeatRule.daily);
      expect(keys([e], '2024-05-01', '2024-05-01'), ['2024-05-01']);
    });
  });

  group('weekly', () {
    test('repeats on the same weekday', () {
      final e = ev(date: '2024-01-03', repeat: RepeatRule.weekly);
      expect(keys([e], '2024-01-01', '2024-01-31'), [
        '2024-01-03',
        '2024-01-10',
        '2024-01-17',
        '2024-01-24',
        '2024-01-31',
      ]);
    });

    test('range starting mid-cycle', () {
      final e = ev(date: '2024-01-03', repeat: RepeatRule.weekly);
      expect(keys([e], '2024-01-08', '2024-01-16'), ['2024-01-10']);
      expect(keys([e], '2024-01-04', '2024-01-10'), ['2024-01-10']);
      expect(keys([e], '2024-01-10', '2024-01-10'), ['2024-01-10']);
    });

    test('crosses the year boundary', () {
      final e = ev(date: '2024-12-25', repeat: RepeatRule.weekly);
      expect(keys([e], '2025-01-01', '2025-01-15'),
          ['2025-01-01', '2025-01-08', '2025-01-15']);
    });

    test('never before start', () {
      final e = ev(date: '2024-01-03', repeat: RepeatRule.weekly);
      expect(keys([e], '2023-12-25', '2024-01-09'), ['2024-01-03']);
    });
  });

  group('monthly', () {
    test('keeps the day of month', () {
      final e = ev(date: '2024-01-15', repeat: RepeatRule.monthly);
      expect(keys([e], '2024-01-01', '2024-04-30'),
          ['2024-01-15', '2024-02-15', '2024-03-15', '2024-04-15']);
    });

    test('day 31 skips months that lack it', () {
      final e = ev(date: '2024-01-31', repeat: RepeatRule.monthly);
      expect(keys([e], '2024-01-01', '2024-05-31'),
          ['2024-01-31', '2024-03-31', '2024-05-31']);
    });

    test('day 30 skips February', () {
      final e = ev(date: '2024-01-30', repeat: RepeatRule.monthly);
      expect(keys([e], '2024-02-01', '2024-03-31'), ['2024-03-30']);
    });

    test('day 29 starting Feb 29 skips non-leap Februaries', () {
      final e = ev(date: '2024-02-29', repeat: RepeatRule.monthly);
      expect(keys([e], '2024-02-01', '2025-03-31'), [
        '2024-02-29',
        '2024-03-29',
        '2024-04-29',
        '2024-05-29',
        '2024-06-29',
        '2024-07-29',
        '2024-08-29',
        '2024-09-29',
        '2024-10-29',
        '2024-11-29',
        '2024-12-29',
        '2025-01-29',
        '2025-03-29',
      ]);
    });

    test('crosses the year boundary', () {
      final e = ev(date: '2024-11-20', repeat: RepeatRule.monthly);
      expect(keys([e], '2024-12-01', '2025-01-31'),
          ['2024-12-20', '2025-01-20']);
    });

    test('never before start', () {
      final e = ev(date: '2024-03-15', repeat: RepeatRule.monthly);
      expect(keys([e], '2024-01-01', '2024-04-30'),
          ['2024-03-15', '2024-04-15']);
    });
  });

  group('yearly', () {
    test('repeats on the same month and day', () {
      final e = ev(date: '2020-05-10', repeat: RepeatRule.yearly);
      expect(keys([e], '2023-01-01', '2025-12-31'),
          ['2023-05-10', '2024-05-10', '2025-05-10']);
    });

    test('Feb 29 falls back to Feb 28 in non-leap years', () {
      final e = ev(date: '2024-02-29', repeat: RepeatRule.yearly);
      expect(keys([e], '2024-01-01', '2028-12-31'), [
        '2024-02-29',
        '2025-02-28',
        '2026-02-28',
        '2027-02-28',
        '2028-02-29',
      ]);
    });

    test('Feb 29 in 2100 (non-leap century year) falls back to Feb 28', () {
      final e = ev(date: '2024-02-29', repeat: RepeatRule.yearly);
      expect(keys([e], '2099-01-01', '2101-03-01'),
          ['2099-02-28', '2100-02-28', '2101-02-28']);
    });

    test('Feb 29 series yields nothing in a range that lies between leap days',
        () {
      final e = ev(date: '2024-02-29', repeat: RepeatRule.yearly);
      expect(keys([e], '2025-03-01', '2025-12-31'), isEmpty);
    });

    test('a start date in the future yields nothing in an earlier range', () {
      final e = ev(date: '2030-01-01', repeat: RepeatRule.yearly);
      expect(keys([e], '2024-01-01', '2025-12-31'), isEmpty);
    });
  });

  group('ordering and filtering', () {
    test('sorted by date, then time, untimed first', () {
      final events = [
        ev(title: 'A', date: '2024-05-02', time: '09:00'),
        ev(title: 'B', date: '2024-05-02'),
        ev(title: 'C', date: '2024-05-02', time: '08:00'),
        ev(title: 'D', date: '2024-05-01', time: '23:00'),
      ];
      final titles = occurrencesInRange(events, '2024-05-01', '2024-05-31')
          .map((o) => o.event.title)
          .toList();
      expect(titles, ['D', 'B', 'C', 'A']);
    });

    test('same date and time sorted by title; untimed titles sorted too', () {
      final events = [
        ev(title: 'zeta', date: '2024-05-02'),
        ev(title: 'alpha', date: '2024-05-02'),
        ev(title: 'mid', date: '2024-05-02', time: '10:00'),
        ev(title: 'beta', date: '2024-05-02', time: '10:00'),
      ];
      final titles = occurrencesInRange(events, '2024-05-02', '2024-05-02')
          .map((o) => o.event.title)
          .toList();
      expect(titles, ['alpha', 'zeta', 'beta', 'mid']);
    });

    test('soft-deleted series produce nothing', () {
      final e = ev(
        date: '2024-05-10',
        repeat: RepeatRule.daily,
        deletedAt: DateTime.utc(2024, 5, 1),
      );
      expect(keys([e], '2024-05-01', '2024-05-31'), isEmpty);
    });

    test('empty event list gives empty result', () {
      expect(occurrencesInRange(const [], '2024-01-01', '2024-12-31'), isEmpty);
    });

    test('invalid event date is skipped without affecting others', () {
      final events = [
        ev(id: 'bad', date: '2024-02-30'),
        ev(id: 'ok', date: '2024-05-10'),
      ];
      final ids = occurrencesInRange(events, '2024-01-01', '2024-12-31')
          .map((o) => o.event.id)
          .toList();
      expect(ids, ['ok']);
    });

    test('inverted range and invalid range keys yield nothing', () {
      final e = ev(date: '2024-05-01');
      expect(keys([e], '2024-05-10', '2024-05-01'), isEmpty);
      expect(keys([e], 'nope', '2024-05-31'), isEmpty);
      expect(keys([e], '2024-05-01', '2024-02-30'), isEmpty);
    });

    test('unknown repeat string falls back to none via RepeatRule.fromValue',
        () {
      expect(RepeatRule.fromValue('hourly'), RepeatRule.none);
      expect(RepeatRule.fromValue(null), RepeatRule.none);
      final e = ev(date: '2024-05-10', repeat: RepeatRule.fromValue('hourly'));
      expect(keys([e], '2024-05-01', '2024-06-30'), ['2024-05-10']);
    });

    test('EventType.fromValue maps unknown to event', () {
      expect(EventType.fromValue('class'), EventType.classes);
      expect(EventType.fromValue('nope'), EventType.event);
      expect(EventType.fromValue(null), EventType.event);
    });

    test('occurrence keeps a reference to its event', () {
      final e = ev(id: 'x', date: '2024-05-10');
      final o = occurrencesInRange([e], '2024-05-01', '2024-05-31').single;
      expect(identical(o.event, e), isTrue);
    });
  });

  group('compareOccurrences', () {
    test('is antisymmetric for mixed timed/untimed items', () {
      final a = EventOccurrence(
          event: ev(title: 'a', time: '09:00'), dateKey: '2024-01-01');
      final b = EventOccurrence(event: ev(title: 'b'), dateKey: '2024-01-01');
      expect(compareOccurrences(a, b), greaterThan(0));
      expect(compareOccurrences(b, a), lessThan(0));
      expect(compareOccurrences(a, a), 0);
    });
  });
}
