import 'package:daily/core/database/app_database.dart';
import 'package:daily/core/database/seed.dart';
import 'package:daily/core/utils/date_utils.dart';
import 'package:daily/features/calendar/data/drift_events_repository.dart';
import 'package:daily/features/calendar/domain/event.dart';
import 'package:daily/features/goals/data/drift_goals_repository.dart';
import 'package:daily/features/goals/domain/goal.dart';
import 'package:daily/features/goals/domain/goal_logic.dart';
import 'package:daily/features/habits/data/drift_habits_repository.dart';
import 'package:daily/features/habits/domain/habit.dart';
import 'package:daily/features/notes/data/drift_notes_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

final _cyrillic = RegExp('[Ѐ-ӿ]');

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDb());
  tearDown(() async => db.close());

  Future<Map<String, int>> counts() async => {
        'events': (await db.select(db.events).get()).length,
        'habits': (await db.select(db.habits).get()).length,
        'habitLogs': (await db.select(db.habitLogs).get()).length,
        'goals': (await db.select(db.goals).get()).length,
        'milestones': (await db.select(db.milestones).get()).length,
        'notes': (await db.select(db.notes).get()).length,
      };

  test('seeds sample rows into an empty database (English)', () async {
    await seedIfEmpty(db, russian: false);
    final today = DateTime.now();
    var runDays = 0;
    for (var i = 1; i <= 10; i++) {
      if (const {1, 3, 5}.contains(addDays(today, -i).weekday)) runDays += 1;
    }
    expect(await counts(), {
      'events': 2,
      'habits': 2,
      'habitLogs': 3 + runDays, // reading: last 3 days; run: Mon/Wed/Fri
      'goals': 2,
      'milestones': 3,
      'notes': 1,
    });
  });

  test('run habit logs fall exactly on Mon/Wed/Fri within the last 10 days',
      () async {
    await seedIfEmpty(db, russian: false);
    final habits = await DriftHabitsRepository(db).watchAll().first;
    final run = habits.firstWhere((h) => h.scheduleType == ScheduleType.weekdays);
    expect(run.weekdays, [1, 3, 5]);
    final logs = await DriftHabitsRepository(db).watchLogs().first;
    final runKeys = logs.where((l) => l.habitId == run.id).map((l) => l.dateKey).toSet();

    final today = DateTime.now();
    final expected = <String>{};
    for (var i = 1; i <= 10; i++) {
      final d = addDays(today, -i);
      if (const {1, 3, 5}.contains(d.weekday)) expected.add(toDateKey(d));
    }
    expect(runKeys, expected);
  });

  test('reading habit logs are the last 3 days, not today', () async {
    await seedIfEmpty(db, russian: false);
    final habits = await DriftHabitsRepository(db).watchAll().first;
    final read = habits.firstWhere((h) => h.scheduleType == ScheduleType.daily);
    final logs = await DriftHabitsRepository(db).watchLogs().first;
    final readKeys = logs.where((l) => l.habitId == read.id).map((l) => l.dateKey).toSet();
    final today = DateTime.now();
    expect(readKeys, {
      toDateKey(addDays(today, -1)),
      toDateKey(addDays(today, -2)),
      toDateKey(addDays(today, -3)),
    });
  });

  test('class event is weekly at 18:30 starting two weeks ago', () async {
    await seedIfEmpty(db, russian: false);
    final evs = await DriftEventsRepository(db).watchAll().first;
    final cls = evs.firstWhere((e) => e.type == EventType.classes);
    expect(cls.repeat, RepeatRule.weekly);
    expect(cls.time, '18:30');
    expect(cls.date, toDateKey(addDays(DateTime.now(), -14)));
  });

  test('birthday is yearly, anchored in 1980, and falls 3 days from now',
      () async {
    await seedIfEmpty(db, russian: false);
    final evs = await DriftEventsRepository(db).watchAll().first;
    final bday = evs.firstWhere((e) => e.type == EventType.birthday);
    expect(bday.repeat, RepeatRule.yearly);
    expect(bday.date.startsWith('1980-'), isTrue);
    expect(bday.date.substring(5), toDateKey(addDays(DateTime.now(), 3)).substring(5));
    expect(fromDateKey(bday.date), isNotNull);
  });

  test('big goal: milestones, deadline in 60 days, one of three done', () async {
    await seedIfEmpty(db, russian: false);
    final goals = await DriftGoalsRepository(db).watchAll().first;
    final milestones = await DriftGoalsRepository(db).watchMilestones().first;
    final big = goals.firstWhere((g) => g.size == GoalSize.big);
    expect(big.mode, GoalMode.milestones);
    expect(big.deadline, toDateKey(addDays(DateTime.now(), 60)));
    final ms = milestones.where((m) => m.goalId == big.id).toList();
    expect(ms.length, 3);
    expect(ms.where((m) => m.done).length, 1);
    expect(goalProgress(big, milestones, const []), 33);
    final third = ms.firstWhere((m) => m.sortOrder == 2);
    expect(third.deadline, toDateKey(addDays(DateTime.now(), 7)));
  });

  test('small goal is linked to the running habit with target 20', () async {
    await seedIfEmpty(db, russian: false);
    final goals = await DriftGoalsRepository(db).watchAll().first;
    final habits = await DriftHabitsRepository(db).watchAll().first;
    final logs = await DriftHabitsRepository(db).watchLogs().first;
    final small = goals.firstWhere((g) => g.size == GoalSize.small);
    final run = habits.firstWhere((h) => h.scheduleType == ScheduleType.weekdays);
    expect(small.mode, GoalMode.habit);
    expect(small.habitId, run.id);
    expect(small.target, 20);
    final p = goalProgress(small, const [], logs);
    expect(p, inInclusiveRange(0, 100));
    expect(p, lessThan(100));
  });

  test('seeded note is live and every id is a UUID v4', () async {
    await seedIfEmpty(db, russian: false);
    final notes = await DriftNotesRepository(db).watchAll().first;
    expect(notes.length, 1);
    expect(notes.single.linkedType, isNull);
    final all = [
      ...(await db.select(db.events).get()).map((r) => r.id),
      ...(await db.select(db.habits).get()).map((r) => r.id),
      ...(await db.select(db.goals).get()).map((r) => r.id),
      ...(await db.select(db.milestones).get()).map((r) => r.id),
      ...(await db.select(db.notes).get()).map((r) => r.id),
    ];
    expect(all.length, 2 + 2 + 2 + 3 + 1);
    for (final id in all) {
      expect(id, matches(_uuidV4));
    }
  });

  test('seeds once: a second call adds nothing', () async {
    await seedIfEmpty(db, russian: false);
    final before = await counts();
    final idsBefore = (await db.select(db.events).get()).map((r) => r.id).toSet();
    await seedIfEmpty(db, russian: false);
    await seedIfEmpty(db, russian: true);
    expect(await counts(), before);
    expect((await db.select(db.events).get()).map((r) => r.id).toSet(), idsBefore);
  });

  test('does not seed when only soft-deleted rows exist', () async {
    await seedIfEmpty(db, russian: false);
    for (final n in await DriftNotesRepository(db).watchAll().first) {
      await DriftNotesRepository(db).remove(n.id);
    }
    for (final e in await DriftEventsRepository(db).watchAll().first) {
      await DriftEventsRepository(db).remove(e.id);
    }
    final before = await counts();
    await seedIfEmpty(db, russian: false);
    expect(await counts(), before, reason: 'deleted rows still count as data');
  });

  test('russian seed uses Cyrillic titles and matching structure', () async {
    await seedIfEmpty(db, russian: true);
    final evs = await DriftEventsRepository(db).watchAll().first;
    final habits = await DriftHabitsRepository(db).watchAll().first;
    final goals = await DriftGoalsRepository(db).watchAll().first;
    final notes = await DriftNotesRepository(db).watchAll().first;
    expect(evs.every((e) => _cyrillic.hasMatch(e.title)), isTrue,
        reason: evs.map((e) => e.title).join(' | '));
    expect(habits.every((h) => _cyrillic.hasMatch(h.name)), isTrue);
    expect(goals.every((g) => _cyrillic.hasMatch(g.title)), isTrue);
    expect(_cyrillic.hasMatch(notes.single.body), isTrue);
  });

  test('english seed uses English titles (no Cyrillic)', () async {
    await seedIfEmpty(db, russian: false);
    final evs = await DriftEventsRepository(db).watchAll().first;
    expect(evs.any((e) => e.title == 'English class'), isTrue);
    expect(evs.any((e) => _cyrillic.hasMatch(e.title)), isFalse);
  });
}
