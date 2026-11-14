import 'package:daily/features/goals/domain/goal.dart';
import 'package:daily/features/goals/domain/goal_logic.dart';
import 'package:daily/features/habits/domain/habit.dart';
import 'package:daily/features/weather/domain/weather_data.dart';
import 'package:flutter_test/flutter_test.dart';

final _t = DateTime.utc(2024, 1, 1);

Goal goal({
  String id = 'g1',
  GoalMode mode = GoalMode.manual,
  int manualProgress = 0,
  String? habitId,
  int? target,
}) {
  return Goal(
    id: id,
    title: 'G',
    size: GoalSize.big,
    mode: mode,
    manualProgress: manualProgress,
    habitId: habitId,
    target: target,
    createdAt: _t,
    updatedAt: _t,
  );
}

Milestone ms(String goalId, bool done, {DateTime? deletedAt}) => Milestone(
      id: 'm${goalId}_${done}_${deletedAt == null ? 'live' : 'del'}_${DateTime.now().microsecondsSinceEpoch}',
      goalId: goalId,
      title: 's',
      done: done,
      sortOrder: 0,
      createdAt: _t,
      updatedAt: _t,
      deletedAt: deletedAt,
    );

List<HabitLog> logsFor(String habitId, List<String> keys) => [
      for (var i = 0; i < keys.length; i++)
        HabitLog(
          id: '$habitId-$i',
          habitId: habitId,
          dateKey: keys[i],
          createdAt: _t,
          updatedAt: _t,
        ),
    ];

void main() {
  group('goalProgress: manual', () {
    test('returns manualProgress', () {
      expect(goalProgress(goal(manualProgress: 40), const [], const []), 40);
    });

    test('clamps to 0..100', () {
      expect(goalProgress(goal(manualProgress: 150), const [], const []), 100);
      expect(goalProgress(goal(manualProgress: -20), const [], const []), 0);
    });

    test('manual mode ignores milestones and logs', () {
      final g = goal(manualProgress: 30);
      expect(
        goalProgress(g, [ms('g1', true), ms('g1', true)],
            logsFor('h1', ['2024-01-01'])),
        30,
      );
    });
  });

  group('goalProgress: milestones', () {
    test('zero milestones gives 0 (no divide by zero)', () {
      expect(goalProgress(goal(mode: GoalMode.milestones), const [], const []), 0);
    });

    test('percentage of completed milestones, rounded', () {
      final g = goal(mode: GoalMode.milestones);
      expect(
        goalProgress(g, [ms('g1', true), ms('g1', false), ms('g1', false)],
            const []),
        33,
      );
      expect(
        goalProgress(g, [ms('g1', true), ms('g1', true), ms('g1', false)],
            const []),
        67,
      );
      expect(goalProgress(g, [ms('g1', true), ms('g1', true)], const []), 100);
      expect(goalProgress(g, [ms('g1', false)], const []), 0);
    });

    test('ignores other goals and soft-deleted milestones', () {
      final g = goal(mode: GoalMode.milestones);
      final list = [
        ms('g1', true),
        ms('g1', false),
        ms('g2', true),
        ms('g2', true),
        ms('g2', true),
        ms('g1', true, deletedAt: DateTime.utc(2024, 1, 2)),
      ];
      expect(goalProgress(g, list, const []), 50);
    });

    test('only deleted milestones gives 0 (not a divide by zero)', () {
      final g = goal(mode: GoalMode.milestones);
      expect(
        goalProgress(g, [ms('g1', true, deletedAt: DateTime.utc(2024, 1, 2))],
            const []),
        0,
      );
    });
  });

  group('goalProgress: habit', () {
    test('counts distinct check-in days over the target', () {
      final g = goal(mode: GoalMode.habit, habitId: 'h1', target: 10);
      expect(
        goalProgress(g, const [],
            logsFor('h1', ['2024-01-01', '2024-01-02', '2024-01-03'])),
        30,
      );
    });

    test('duplicate logs on the same day count once', () {
      final g = goal(mode: GoalMode.habit, habitId: 'h1', target: 10);
      expect(
        goalProgress(g, const [],
            logsFor('h1', ['2024-01-01', '2024-01-01', '2024-01-02'])),
        20,
      );
    });

    test('clamps to 100 when check-ins exceed the target', () {
      final g = goal(mode: GoalMode.habit, habitId: 'h1', target: 10);
      final keys = [for (var i = 1; i <= 12; i++) '2024-01-${i.toString().padLeft(2, '0')}'];
      expect(goalProgress(g, const [], logsFor('h1', keys)), 100);
    });

    test('ignores other habits and deleted logs', () {
      final g = goal(mode: GoalMode.habit, habitId: 'h1', target: 4);
      final logs = [
        ...logsFor('h1', ['2024-01-01', '2024-01-02']),
        ...logsFor('h2', ['2024-01-03', '2024-01-04', '2024-01-05', '2024-01-06', '2024-01-07']),
        HabitLog(
          id: 'del',
          habitId: 'h1',
          dateKey: '2024-01-09',
          createdAt: _t,
          updatedAt: _t,
          deletedAt: DateTime.utc(2024, 1, 10),
        ),
      ];
      expect(goalProgress(g, const [], logs), 50);
    });

    test('0 with no linked habit, zero/null target, or no logs', () {
      final logs = logsFor('h1', ['2024-01-01']);
      expect(
        goalProgress(goal(mode: GoalMode.habit, habitId: null, target: 10), const [], logs),
        0,
      );
      expect(
        goalProgress(goal(mode: GoalMode.habit, habitId: 'h1', target: 0), const [], logs),
        0,
      );
      expect(
        goalProgress(goal(mode: GoalMode.habit, habitId: 'h1', target: null), const [], logs),
        0,
      );
      expect(
        goalProgress(goal(mode: GoalMode.habit, habitId: 'h1', target: -5), const [], logs),
        0,
      );
      expect(
        goalProgress(goal(mode: GoalMode.habit, habitId: 'h1', target: 5), const [], const []),
        0,
      );
    });

    test('1 of 3 rounds to 33 and result is an int in range', () {
      final g = goal(mode: GoalMode.habit, habitId: 'h1', target: 3);
      final v = goalProgress(g, const [], logsFor('h1', ['2024-01-01']));
      expect(v, 33);
    });
  });

  group('enum fromValue fallbacks', () {
    test('GoalMode and GoalSize fall back safely', () {
      expect(GoalMode.fromValue('habit'), GoalMode.habit);
      expect(GoalMode.fromValue('bogus'), GoalMode.manual);
      expect(GoalMode.fromValue(null), GoalMode.manual);
      expect(GoalSize.fromValue('big'), GoalSize.big);
      expect(GoalSize.fromValue(null), GoalSize.small);
    });

    test('ScheduleType falls back to daily', () {
      expect(ScheduleType.fromValue('weekdays'), ScheduleType.weekdays);
      expect(ScheduleType.fromValue('nope'), ScheduleType.daily);
    });
  });

  group('describeCode (WMO)', () {
    test('maps every documented code to its kind', () {
      const expected = <int, WeatherKind>{
        0: WeatherKind.clear,
        1: WeatherKind.mostlyClear,
        2: WeatherKind.partlyCloudy,
        3: WeatherKind.overcast,
        45: WeatherKind.fog,
        48: WeatherKind.fog,
        51: WeatherKind.drizzle,
        53: WeatherKind.drizzle,
        55: WeatherKind.drizzle,
        56: WeatherKind.freezingDrizzle,
        57: WeatherKind.freezingDrizzle,
        61: WeatherKind.rain,
        63: WeatherKind.rain,
        65: WeatherKind.rain,
        66: WeatherKind.freezingRain,
        67: WeatherKind.freezingRain,
        71: WeatherKind.snow,
        73: WeatherKind.snow,
        75: WeatherKind.snow,
        77: WeatherKind.snowGrains,
        80: WeatherKind.showers,
        81: WeatherKind.showers,
        82: WeatherKind.showers,
        85: WeatherKind.snowShowers,
        86: WeatherKind.snowShowers,
        95: WeatherKind.thunderstorm,
        96: WeatherKind.thunderHail,
        99: WeatherKind.thunderHail,
      };
      expected.forEach((code, kind) {
        expect(describeCode(code), kind, reason: 'code $code');
      });
    });

    test('unknown codes give unknown', () {
      for (final c in [4, 10, 58, 90, 100, -1, 999]) {
        expect(describeCode(c), WeatherKind.unknown, reason: 'code $c');
      }
    });

    test('null gives unknown, never clear sky', () {
      expect(describeCode(null), WeatherKind.unknown);
      expect(describeCode(null), isNot(WeatherKind.clear));
    });

    test('every kind has a non-empty emoji that is real text, not mojibake', () {
      for (final k in WeatherKind.values) {
        expect(k.emoji, isNotEmpty, reason: k.name);
        final first = k.emoji.runes.first;
        // Real emoji/symbols start at U+2000 or above. Mojibake of UTF-8 read as
        // cp1251/cp1252 yields Latin-1 / Cyrillic code points (< U+0100 or U+0400..).
        expect(first, greaterThanOrEqualTo(0x2000),
            reason: '${k.name} emoji looks mis-decoded: ${k.emoji}');
      }
    });

    test('WeatherCurrent / WeatherData constructors keep nulls', () {
      const d = WeatherData(
        current: WeatherCurrent(),
        daily: [WeatherDay(date: '2024-01-01')],
      );
      expect(d.current.temp, isNull);
      expect(d.daily.single.max, isNull);
    });
  });
}
