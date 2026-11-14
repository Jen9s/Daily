import 'package:daily/core/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:daily/features/calendar/data/drift_events_repository.dart';
import 'package:daily/features/goals/data/drift_goals_repository.dart';
import 'package:daily/features/goals/domain/goal.dart';
import 'package:daily/features/notes/data/drift_notes_repository.dart';
import 'package:daily/features/notes/domain/note.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

Future<void> tick() => Future<void>.delayed(const Duration(milliseconds: 1100));

void main() {
  late AppDatabase db;
  late DriftGoalsRepository goals;
  late DriftNotesRepository notes;
  late DriftEventsRepository events;

  setUp(() {
    db = openTestDb();
    goals = DriftGoalsRepository(db);
    notes = DriftNotesRepository(db);
    events = DriftEventsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('goals repository', () {
    test('add applies defaults and stores fields', () async {
      final g = await goals.add(title: 'Learn', size: GoalSize.small);
      expect(g.mode, GoalMode.manual);
      expect(g.manualProgress, 0);
      expect(g.deadline, isNull);
      expect(g.habitId, isNull);
      expect(g.target, isNull);
      expect(g.createdAt.isUtc, isTrue);
      expect(g.deletedAt, isNull);
    });

    test('add stores deadline, habit link and target', () async {
      final g = await goals.add(
        title: 'Run 100 km',
        size: GoalSize.big,
        deadline: '2025-12-31',
        mode: GoalMode.habit,
        habitId: 'h1',
        target: 100,
      );
      final live = (await goals.watchAll().first).single;
      expect(live.id, g.id);
      expect(live.deadline, '2025-12-31');
      expect(live.habitId, 'h1');
      expect(live.target, 100);
      expect(live.mode, GoalMode.habit);
      expect(live.size, GoalSize.big);
    });

    test('update changes fields, can clear deadline, and bumps updatedAt',
        () async {
      final g = await goals.add(
        title: 'A',
        size: GoalSize.small,
        deadline: '2025-01-01',
        manualProgress: 10,
      );
      await tick();
      await goals.update(g.copyWith(
        title: 'B',
        deadline: () => null,
        mode: GoalMode.milestones,
        manualProgress: 55,
      ));
      final u = (await goals.watchAll().first).single;
      expect(u.title, 'B');
      expect(u.deadline, isNull);
      expect(u.mode, GoalMode.milestones);
      expect(u.manualProgress, 55);
      expect(u.createdAt, g.createdAt);
      expect(u.updatedAt.isAfter(g.updatedAt), isTrue);
    });

    test('remove soft-deletes the goal and its milestones; clears note links',
        () async {
      final g = await goals.add(title: 'G', size: GoalSize.big, mode: GoalMode.milestones);
      await goals.addMilestone(goalId: g.id, title: 'm1');
      await goals.addMilestone(goalId: g.id, title: 'm2');
      await notes.add(body: 'n', linkedType: NoteLinkType.goal, linkedId: g.id);

      await goals.remove(g.id);

      expect(await goals.watchAll().first, isEmpty);
      expect(await goals.watchMilestones().first, isEmpty);
      final rawMs = await db.select(db.milestones).get();
      expect(rawMs.length, 2, reason: 'milestones soft-deleted, not removed');
      expect(rawMs.every((m) => m.deletedAt != null), isTrue);
      final n = (await notes.watchAll().first).single;
      expect(n.linkedType, isNull);
      expect(n.linkedId, isNull);
    });

    test('remove does not affect other goals milestones', () async {
      final g1 = await goals.add(title: 'G1', size: GoalSize.small, mode: GoalMode.milestones);
      final g2 = await goals.add(title: 'G2', size: GoalSize.small, mode: GoalMode.milestones);
      await goals.addMilestone(goalId: g2.id, title: 'keep');
      await goals.remove(g1.id);
      final ms = await goals.watchMilestones().first;
      expect(ms.single.goalId, g2.id);
    });

    test('update on a removed goal does not revive it', () async {
      final g = await goals.add(title: 'G', size: GoalSize.small);
      await goals.remove(g.id);
      await goals.update(g.copyWith(title: 'Zombie'));
      expect(await goals.watchAll().first, isEmpty);
    });
  });

  group('milestones', () {
    test('addMilestone defaults to not done and auto-increments sortOrder',
        () async {
      final g = await goals.add(title: 'G', size: GoalSize.big, mode: GoalMode.milestones);
      final m0 = await goals.addMilestone(goalId: g.id, title: 'a');
      final m1 = await goals.addMilestone(goalId: g.id, title: 'b', deadline: '2025-01-02');
      final m2 = await goals.addMilestone(goalId: g.id, title: 'c');
      expect(m0.done, isFalse);
      expect([m0.sortOrder, m1.sortOrder, m2.sortOrder], [0, 1, 2]);
      expect(m1.deadline, '2025-01-02');
      expect(m0.goalId, g.id);
    });

    test('explicit sortOrder is respected and watchMilestones sorts by it',
        () async {
      final g = await goals.add(title: 'G', size: GoalSize.big);
      await goals.addMilestone(goalId: g.id, title: 'third', sortOrder: 5);
      await goals.addMilestone(goalId: g.id, title: 'first', sortOrder: 1);
      await goals.addMilestone(goalId: g.id, title: 'second', sortOrder: 3);
      final titles = (await goals.watchMilestones().first).map((m) => m.title).toList();
      expect(titles, ['first', 'second', 'third']);
    });

    test('auto sortOrder is per goal', () async {
      final g1 = await goals.add(title: 'G1', size: GoalSize.big);
      final g2 = await goals.add(title: 'G2', size: GoalSize.big);
      await goals.addMilestone(goalId: g1.id, title: 'x');
      await goals.addMilestone(goalId: g1.id, title: 'y');
      final first2 = await goals.addMilestone(goalId: g2.id, title: 'z');
      expect(first2.sortOrder, 0);
    });

    test('updateMilestone marks done and bumps updatedAt', () async {
      final g = await goals.add(title: 'G', size: GoalSize.big);
      final m = await goals.addMilestone(goalId: g.id, title: 'a');
      await tick();
      await goals.updateMilestone(m.copyWith(done: true));
      final u = (await goals.watchMilestones().first).single;
      expect(u.done, isTrue);
      expect(u.title, 'a');
      expect(u.createdAt, m.createdAt);
      expect(u.updatedAt.isAfter(m.updatedAt), isTrue);
    });

    test('updateMilestone can clear deadline', () async {
      final g = await goals.add(title: 'G', size: GoalSize.big);
      final m = await goals.addMilestone(goalId: g.id, title: 'a', deadline: '2025-01-01');
      await goals.updateMilestone(m.copyWith(deadline: () => null));
      expect((await goals.watchMilestones().first).single.deadline, isNull);
    });

    test('removeMilestone soft-deletes only that milestone', () async {
      final g = await goals.add(title: 'G', size: GoalSize.big);
      final a = await goals.addMilestone(goalId: g.id, title: 'a');
      await goals.addMilestone(goalId: g.id, title: 'b');
      await goals.removeMilestone(a.id);
      final live = await goals.watchMilestones().first;
      expect(live.map((m) => m.title), ['b']);
      final raw = await (db.select(db.milestones)..where((t) => t.id.equals(a.id))).getSingle();
      expect(raw.deletedAt, isNotNull);
    });

    test('removeMilestone twice is a no-op', () async {
      final g = await goals.add(title: 'G', size: GoalSize.big);
      final a = await goals.addMilestone(goalId: g.id, title: 'a');
      await goals.removeMilestone(a.id);
      final first = await (db.select(db.milestones)..where((t) => t.id.equals(a.id))).getSingle();
      await goals.removeMilestone(a.id);
      final second = await (db.select(db.milestones)..where((t) => t.id.equals(a.id))).getSingle();
      expect(second.deletedAt, first.deletedAt);
    });

    test('updateMilestone on a removed milestone does not revive it', () async {
      final g = await goals.add(title: 'G', size: GoalSize.big);
      final a = await goals.addMilestone(goalId: g.id, title: 'a');
      await goals.removeMilestone(a.id);
      await goals.updateMilestone(a.copyWith(done: true));
      expect(await goals.watchMilestones().first, isEmpty);
    });
  });

  group('notes repository', () {
    test('add with no title and no link stores nulls', () async {
      final n = await notes.add(body: 'hello');
      expect(n.title, isNull);
      expect(n.linkedType, isNull);
      expect(n.linkedId, isNull);
      expect(n.body, 'hello');
      expect(n.deletedAt, isNull);
    });

    test('add stores title and link', () async {
      final n = await notes.add(
        title: 'Ideas',
        body: 'b',
        linkedType: NoteLinkType.habit,
        linkedId: 'h9',
      );
      expect(n.title, 'Ideas');
      expect(n.linkedType, NoteLinkType.habit);
      expect(n.linkedId, 'h9');
    });

    test('upsert with null id inserts a new note', () async {
      final n = await notes.upsert(body: 'fresh');
      expect((await notes.watchAll().first).map((x) => x.id), [n.id]);
    });

    test('upsert with a live id updates in place, keeps id and createdAt',
        () async {
      final first = await notes.upsert(body: 'draft');
      await tick();
      final second = await notes.upsert(
        id: first.id,
        title: 'Title',
        body: 'final text',
        linkedType: NoteLinkType.goal,
        linkedId: 'g1',
      );
      expect(second.id, first.id);
      expect(second.title, 'Title');
      expect(second.body, 'final text');
      expect(second.linkedType, NoteLinkType.goal);
      expect(second.linkedId, 'g1');
      expect(second.createdAt, first.createdAt);
      expect(second.updatedAt.isAfter(first.updatedAt), isTrue);
      expect((await notes.watchAll().first).length, 1);
    });

    test('upsert with a live id and null link clears the link', () async {
      final n = await notes.add(body: 'x', linkedType: NoteLinkType.event, linkedId: 'e1');
      await notes.upsert(id: n.id, body: 'x');
      final u = (await notes.watchAll().first).single;
      expect(u.linkedType, isNull);
      expect(u.linkedId, isNull);
    });

    test('upsert with a deleted id never revives the note; inserts a new one',
        () async {
      final n = await notes.add(body: 'old');
      await notes.remove(n.id);
      final created = await notes.upsert(id: n.id, body: 'resurrect?');
      expect(created.id, isNot(n.id), reason: 'deleted id must not be reused');
      final live = await notes.watchAll().first;
      expect(live.map((x) => x.body), ['resurrect?']);
      final raw = await (db.select(db.notes)..where((t) => t.id.equals(n.id))).getSingle();
      expect(raw.deletedAt, isNotNull);
      expect(raw.body, 'old');
    });

    test('upsert with an unknown id inserts a note with that id', () async {
      final n = await notes.upsert(id: 'client-chosen-id', body: 'hi');
      expect(n.id, 'client-chosen-id');
    });

    test('update writes title, body and link, bumps updatedAt', () async {
      final n = await notes.add(body: 'a');
      await tick();
      await notes.update(n.copyWith(
        title: () => 'T',
        body: 'b',
        linkedType: () => NoteLinkType.event,
        linkedId: () => 'e1',
      ));
      final u = (await notes.watchAll().first).single;
      expect(u.title, 'T');
      expect(u.body, 'b');
      expect(u.linkedType, NoteLinkType.event);
      expect(u.linkedId, 'e1');
      expect(u.updatedAt.isAfter(n.updatedAt), isTrue);
    });

    test('remove hides the note from watchAll', () async {
      final n = await notes.add(body: 'bye');
      await notes.remove(n.id);
      expect(await notes.watchAll().first, isEmpty);
    });

    test('watchAll is newest first by updatedAt', () async {
      final a = await notes.add(body: 'a');
      await tick();
      await notes.add(body: 'b');
      expect((await notes.watchAll().first).map((x) => x.body), ['b', 'a']);
      await tick();
      await notes.update(a.copyWith(body: 'a2'));
      expect((await notes.watchAll().first).map((x) => x.body), ['a2', 'b']);
    });

    test('watchAll emits when a note is added', () async {
      final next = notes.watchAll().firstWhere((l) => l.isNotEmpty);
      await notes.add(body: 'live');
      expect((await next).single.body, 'live');
    });

    test('an unknown linkedType stored in the database reads back as null',
        () async {
      await db.into(db.notes).insert(NotesCompanion.insert(
            id: 'raw1',
            createdAt: DateTime.utc(2024, 1, 1),
            updatedAt: DateTime.utc(2024, 1, 1),
            body: 'x',
            linkedType: const Value('spaceship'),
            linkedId: const Value('zzz'),
          ));
      final n = (await notes.watchAll().first).single;
      expect(n.linkedType, isNull);
      expect(n.linkedId, 'zzz');
    });
  });

  group('events repository extras', () {
    test('remove of an unknown id does not throw', () async {
      await events.remove('does-not-exist');
      expect(await events.watchAll().first, isEmpty);
    });
  });
}
