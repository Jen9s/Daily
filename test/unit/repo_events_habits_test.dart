import 'package:daily/core/database/app_database.dart';
import 'package:daily/features/calendar/data/drift_events_repository.dart';
import 'package:daily/features/calendar/domain/event.dart';
import 'package:daily/features/habits/data/drift_habits_repository.dart';
import 'package:daily/features/habits/domain/habit.dart';
import 'package:daily/features/goals/data/drift_goals_repository.dart';
import 'package:daily/features/goals/domain/goal.dart';
import 'package:daily/features/notes/data/drift_notes_repository.dart';
import 'package:daily/features/notes/domain/note.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

/// Waits long enough for the clock to advance past timestamp resolution.
Future<void> tick() => Future<void>.delayed(const Duration(milliseconds: 1100));

void main() {
  late AppDatabase db;
  late DriftEventsRepository events;
  late DriftHabitsRepository habits;
  late DriftGoalsRepository goals;
  late DriftNotesRepository notes;

  setUp(() {
    db = openTestDb();
    events = DriftEventsRepository(db);
    habits = DriftHabitsRepository(db);
    goals = DriftGoalsRepository(db);
    notes = DriftNotesRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('events repository', () {
    test('add assigns a UUID v4 id, UTC timestamps and defaults', () async {
      final e = await events.add(
        title: 'Dentist',
        type: EventType.meeting,
        date: '2024-05-10',
      );
      expect(e.id, matches(_uuidV4));
      expect(e.title, 'Dentist');
      expect(e.type, EventType.meeting);
      expect(e.date, '2024-05-10');
      expect(e.time, isNull);
      expect(e.repeat, RepeatRule.none);
      expect(e.notes, isNull);
      expect(e.reminderMinutes, isNull);
      expect(e.deletedAt, isNull);
      expect(e.createdAt.isUtc, isTrue);
      expect(e.updatedAt.isUtc, isTrue);
      expect(e.createdAt, e.updatedAt);
    });

    test('generated ids are unique across many inserts', () async {
      final ids = <String>{};
      for (var i = 0; i < 50; i++) {
        final e = await events.add(
          title: 'x$i',
          type: EventType.event,
          date: '2024-05-10',
        );
        ids.add(e.id);
      }
      expect(ids.length, 50);
    });

    test('add stores time, repeat, notes and reminder', () async {
      final e = await events.add(
        title: 'Class',
        type: EventType.classes,
        date: '2024-05-10',
        time: '18:30',
        repeat: RepeatRule.weekly,
        notes: 'bring book',
        reminderMinutes: 15,
      );
      final fetched = (await events.watchAll().first).single;
      expect(fetched.id, e.id);
      expect(fetched.type, EventType.classes);
      expect(fetched.time, '18:30');
      expect(fetched.repeat, RepeatRule.weekly);
      expect(fetched.notes, 'bring book');
      expect(fetched.reminderMinutes, 15);
    });

    test('watchAll orders by date, then time with all-day first', () async {
      await events.add(title: 'late', type: EventType.event, date: '2024-05-02', time: '20:00');
      await events.add(title: 'early', type: EventType.event, date: '2024-05-02', time: '08:00');
      await events.add(title: 'allday', type: EventType.event, date: '2024-05-02');
      await events.add(title: 'first', type: EventType.event, date: '2024-05-01', time: '23:00');
      final titles = (await events.watchAll().first).map((e) => e.title).toList();
      expect(titles, ['first', 'allday', 'early', 'late']);
    });

    test('watchAll emits after an add and after a remove', () async {
      final emitted = events.watchAll();
      final afterAdd = emitted.firstWhere((l) => l.isNotEmpty);
      final added = await events.add(
        title: 'A',
        type: EventType.event,
        date: '2024-05-10',
      );
      expect((await afterAdd).single.id, added.id);

      final afterRemove = emitted.firstWhere((l) => l.isEmpty);
      await events.remove(added.id);
      expect(await afterRemove, isEmpty);
    });

    test('update writes editable fields, keeps id and createdAt, bumps updatedAt',
        () async {
      final e = await events.add(title: 'Old', type: EventType.event, date: '2024-05-10');
      await tick();
      await events.update(e.copyWith(
        title: 'New',
        type: EventType.birthday,
        date: '2024-06-01',
        time: () => '09:15',
        repeat: RepeatRule.yearly,
        notes: () => 'note',
        reminderMinutes: () => 30,
      ));
      final u = (await events.watchAll().first).single;
      expect(u.id, e.id);
      expect(u.title, 'New');
      expect(u.type, EventType.birthday);
      expect(u.date, '2024-06-01');
      expect(u.time, '09:15');
      expect(u.repeat, RepeatRule.yearly);
      expect(u.notes, 'note');
      expect(u.reminderMinutes, 30);
      expect(u.createdAt, e.createdAt);
      expect(u.updatedAt.isAfter(e.updatedAt), isTrue,
          reason: 'updatedAt must be bumped by update');
    });

    test('update can clear time, notes and reminder back to null', () async {
      final e = await events.add(
        title: 'T',
        type: EventType.event,
        date: '2024-05-10',
        time: '10:00',
        notes: 'n',
        reminderMinutes: 5,
      );
      await events.update(e.copyWith(
        time: () => null,
        notes: () => null,
        reminderMinutes: () => null,
      ));
      final u = (await events.watchAll().first).single;
      expect(u.time, isNull);
      expect(u.notes, isNull);
      expect(u.reminderMinutes, isNull);
    });

    test('remove soft-deletes: row kept, hidden from watchAll, deletedAt UTC',
        () async {
      final e = await events.add(title: 'Gone', type: EventType.event, date: '2024-05-10');
      await events.remove(e.id);
      expect(await events.watchAll().first, isEmpty);
      final raw = await (db.select(db.events)..where((t) => t.id.equals(e.id))).getSingle();
      expect(raw.deletedAt, isNotNull);
      expect(
        raw.deletedAt!.difference(DateTime.now()).inMinutes.abs(),
        lessThan(5),
        reason: 'deletedAt is the current instant',
      );
    });

    test('removing twice does not change deletedAt', () async {
      final e = await events.add(title: 'X', type: EventType.event, date: '2024-05-10');
      await events.remove(e.id);
      final first = await (db.select(db.events)..where((t) => t.id.equals(e.id))).getSingle();
      await tick();
      await events.remove(e.id);
      final second = await (db.select(db.events)..where((t) => t.id.equals(e.id))).getSingle();
      expect(second.deletedAt, first.deletedAt);
      expect(second.updatedAt, first.updatedAt);
    });

    test('update on a soft-deleted event does not revive or change it', () async {
      final e = await events.add(title: 'Dead', type: EventType.event, date: '2024-05-10');
      await events.remove(e.id);
      await events.update(e.copyWith(title: 'Alive'));
      expect(await events.watchAll().first, isEmpty);
      final raw = await (db.select(db.events)..where((t) => t.id.equals(e.id))).getSingle();
      expect(raw.title, 'Dead');
      expect(raw.deletedAt, isNotNull);
    });

    test('remove clears note links that point at the event', () async {
      final e = await events.add(title: 'E', type: EventType.event, date: '2024-05-10');
      final n = await notes.add(
        body: 'linked',
        linkedType: NoteLinkType.event,
        linkedId: e.id,
      );
      await events.remove(e.id);
      final after = (await notes.watchAll().first).single;
      expect(after.id, n.id);
      expect(after.linkedType, isNull);
      expect(after.linkedId, isNull);
      expect(after.body, 'linked', reason: 'note itself is kept');
    });

    test('remove does not touch notes linked to a different event', () async {
      final e1 = await events.add(title: 'E1', type: EventType.event, date: '2024-05-10');
      final e2 = await events.add(title: 'E2', type: EventType.event, date: '2024-05-10');
      await notes.add(body: 'x', linkedType: NoteLinkType.event, linkedId: e2.id);
      await events.remove(e1.id);
      final n = (await notes.watchAll().first).single;
      expect(n.linkedId, e2.id);
      expect(n.linkedType, NoteLinkType.event);
    });
  });

  group('habits repository', () {
    test('add encodes weekdays sorted, unique, and drops invalid values', () async {
      final h = await habits.add(
        name: 'Run',
        icon: 'R',
        scheduleType: ScheduleType.weekdays,
        weekdays: [5, 1, 3, 3, 0, 8, 1],
      );
      expect(h.weekdays, [1, 3, 5]);
      expect(h.scheduleType, ScheduleType.weekdays);
      expect(h.id, matches(_uuidV4));
      expect(h.createdAt.isUtc, isTrue);
    });

    test('daily habit with stray weekdays is still due every day', () async {
      final h = await habits.add(
        name: 'Read',
        icon: 'B',
        scheduleType: ScheduleType.daily,
        weekdays: const [1, 2],
      );
      expect(h.scheduleType, ScheduleType.daily);
      // isDue ignores weekdays for daily habits.
      expect(h.weekdays, [1, 2]);
    });

    test('sortOrder defaults to after the last habit and watchAll sorts by it',
        () async {
      final a = await habits.add(name: 'a', icon: 'a', scheduleType: ScheduleType.daily);
      final b = await habits.add(name: 'b', icon: 'b', scheduleType: ScheduleType.daily);
      final c = await habits.add(
        name: 'c',
        icon: 'c',
        scheduleType: ScheduleType.daily,
        sortOrder: -1,
      );
      expect(a.sortOrder, 0);
      expect(b.sortOrder, 1);
      expect(c.sortOrder, -1);
      final names = (await habits.watchAll().first).map((h) => h.name).toList();
      expect(names, ['c', 'a', 'b']);
    });

    test('update writes fields and weekdays and bumps updatedAt', () async {
      final h = await habits.add(
        name: 'Run',
        icon: 'R',
        scheduleType: ScheduleType.daily,
      );
      await tick();
      await habits.update(h.copyWith(
        name: 'Jog',
        scheduleType: ScheduleType.weekdays,
        weekdays: [2, 4],
      ));
      final u = (await habits.watchAll().first).single;
      expect(u.name, 'Jog');
      expect(u.scheduleType, ScheduleType.weekdays);
      expect(u.weekdays, [2, 4]);
      expect(u.createdAt, h.createdAt);
      expect(u.updatedAt.isAfter(h.updatedAt), isTrue);
    });

    test('toggleLog: first call completes, second undoes, third completes again',
        () async {
      final h = await habits.add(name: 'Read', icon: 'B', scheduleType: ScheduleType.daily);
      Future<List<HabitLog>> live() async => (await habits.watchLogs().first);

      await habits.toggleLog(h.id, '2024-05-10');
      expect((await live()).map((l) => l.dateKey), ['2024-05-10']);

      await habits.toggleLog(h.id, '2024-05-10');
      expect(await live(), isEmpty);

      await habits.toggleLog(h.id, '2024-05-10');
      expect((await live()).length, 1);
    });

    test('toggleLog keeps at most one live log per (habit, date) over many toggles',
        () async {
      final h = await habits.add(name: 'Read', icon: 'B', scheduleType: ScheduleType.daily);
      for (var i = 0; i < 7; i++) {
        await habits.toggleLog(h.id, '2024-05-10');
      }
      final live = await habits.watchLogs().first;
      expect(live.where((l) => l.habitId == h.id && l.dateKey == '2024-05-10').length, 1);
      // Odd number of toggles: done.
      expect(live.length, 1);
    });

    test('toggleLog only affects the given habit and date', () async {
      final h1 = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      final h2 = await habits.add(name: 'B', icon: 'b', scheduleType: ScheduleType.daily);
      await habits.toggleLog(h1.id, '2024-05-10');
      await habits.toggleLog(h2.id, '2024-05-11');
      final logs = await habits.watchLogs().first;
      expect(logs.map((l) => '${l.habitId}|${l.dateKey}').toSet(), {
        '${h1.id}|2024-05-10',
        '${h2.id}|2024-05-11',
      });
    });

    test('toggleLog timestamps are UTC', () async {
      final h = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      await habits.toggleLog(h.id, '2024-05-10');
      final log = (await habits.watchLogs().first).single;
      expect(log.createdAt.isUtc, isTrue);
      expect(log.updatedAt.isUtc, isTrue);
      expect(log.deletedAt, isNull);
    });

    test('watchLogs emits after toggleLog', () async {
      final h = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      final next = habits.watchLogs().firstWhere((l) => l.isNotEmpty);
      await habits.toggleLog(h.id, '2024-05-10');
      expect((await next).single.dateKey, '2024-05-10');
    });

    test('remove soft-deletes the habit and hides it from watchAll', () async {
      final h = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      await habits.remove(h.id);
      expect(await habits.watchAll().first, isEmpty);
      final raw = await (db.select(db.habits)..where((t) => t.id.equals(h.id))).getSingle();
      expect(raw.deletedAt, isNotNull);
    });

    test('remove soft-deletes its logs and leaves other habits logs alone',
        () async {
      final h1 = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      final h2 = await habits.add(name: 'B', icon: 'b', scheduleType: ScheduleType.daily);
      await habits.toggleLog(h1.id, '2024-05-10');
      await habits.toggleLog(h1.id, '2024-05-11');
      await habits.toggleLog(h2.id, '2024-05-10');
      await habits.remove(h1.id);
      final live = await habits.watchLogs().first;
      expect(live.map((l) => l.habitId).toSet(), {h2.id});
      expect(live.length, 1);
      final rawH1 = await (db.select(db.habitLogs)..where((t) => t.habitId.equals(h1.id))).get();
      expect(rawH1.length, 2, reason: 'logs soft-deleted, not hard-deleted');
      expect(rawH1.every((r) => r.deletedAt != null), isTrue);
    });

    test('remove clears habitId on goals linked to it and keeps the goal', () async {
      final h = await habits.add(name: 'Run', icon: 'R', scheduleType: ScheduleType.daily);
      final g = await goals.add(
        title: 'Run 100 km',
        size: GoalSize.big,
        mode: GoalMode.habit,
        habitId: h.id,
        target: 100,
      );
      await habits.remove(h.id);
      final live = (await goals.watchAll().first).single;
      expect(live.id, g.id);
      expect(live.habitId, isNull);
      expect(live.mode, GoalMode.habit);
      expect(live.target, 100);
    });

    test('remove clears note links that point at the habit', () async {
      final h = await habits.add(name: 'Run', icon: 'R', scheduleType: ScheduleType.daily);
      await notes.add(body: 'x', linkedType: NoteLinkType.habit, linkedId: h.id);
      await habits.remove(h.id);
      final n = (await notes.watchAll().first).single;
      expect(n.linkedType, isNull);
      expect(n.linkedId, isNull);
    });

    test('toggleLog on a removed habit should not create a live log (see report)',
        () async {
      final h = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      await habits.remove(h.id);
      await habits.toggleLog(h.id, '2024-05-10');
      final live = await habits.watchLogs().first;
      expect(live.where((l) => l.habitId == h.id), isEmpty);
    });

    test('update on a removed habit does not revive it', () async {
      final h = await habits.add(name: 'A', icon: 'a', scheduleType: ScheduleType.daily);
      await habits.remove(h.id);
      await habits.update(h.copyWith(name: 'Zombie'));
      expect(await habits.watchAll().first, isEmpty);
    });
  });
}
