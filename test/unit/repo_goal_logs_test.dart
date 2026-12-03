import 'package:daily/core/database/app_database.dart';
import 'package:daily/features/goals/data/drift_goals_repository.dart';
import 'package:daily/features/goals/domain/goal.dart';
import 'package:daily/features/notes/data/drift_notes_repository.dart';
import 'package:daily/features/notes/domain/note.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftGoalsRepository goals;

  setUp(() {
    db = openTestDb();
    goals = DriftGoalsRepository(db);
  });

  tearDown(() async => db.close());

  Future<Goal> newGoal([String title = 'Run 100 km']) =>
      goals.add(title: title, size: GoalSize.big);

  /// Every row in goal_logs, including soft-deleted ones.
  Future<List<GoalLogRow>> allRows() => db.select(db.goalLogs).get();

  group('toggleGoalLog', () {
    test('on -> off -> on for one day leaves one live check-in', () async {
      final g = await newGoal();

      await goals.toggleGoalLog(g.id, '2026-12-03');
      var live = await goals.watchGoalLogs().first;
      expect(live.map((l) => l.dateKey), ['2026-12-03']);

      await goals.toggleGoalLog(g.id, '2026-12-03');
      live = await goals.watchGoalLogs().first;
      expect(live, isEmpty);

      await goals.toggleGoalLog(g.id, '2026-12-03');
      live = await goals.watchGoalLogs().first;
      expect(live.length, 1);
      expect(live.single.goalId, g.id);

      // Two physical rows: the first was soft-deleted, not hard-deleted.
      final rows = await allRows();
      expect(rows.length, 2);
      expect(rows.where((r) => r.deletedAt == null).length, 1);
      expect(rows.where((r) => r.deletedAt != null).length, 1);
    });

    test('toggling one day does not touch other days of the same goal',
        () async {
      final g = await newGoal();
      await goals.toggleGoalLog(g.id, '2026-12-01');
      await goals.toggleGoalLog(g.id, '2026-12-02');
      await goals.toggleGoalLog(g.id, '2026-12-01');
      final live = await goals.watchGoalLogs().first;
      expect(live.map((l) => l.dateKey), ['2026-12-02']);
    });

    test('check-ins are per goal: same day on two goals are independent',
        () async {
      final a = await newGoal('A');
      final b = await newGoal('B');
      await goals.toggleGoalLog(a.id, '2026-12-03');
      await goals.toggleGoalLog(b.id, '2026-12-03');
      await goals.toggleGoalLog(a.id, '2026-12-03'); // off for A only

      final live = await goals.watchGoalLogs().first;
      expect(live.length, 1);
      expect(live.single.goalId, b.id);
    });

    test('toggle for an unknown goal id is a no-op and writes no row',
        () async {
      await goals.toggleGoalLog('does-not-exist', '2026-12-03');
      expect(await allRows(), isEmpty);
      expect(await goals.watchGoalLogs().first, isEmpty);
    });

    test('toggle for a soft-deleted goal is a no-op and writes no row',
        () async {
      final g = await newGoal();
      await goals.remove(g.id);
      final before = (await allRows()).length;
      await goals.toggleGoalLog(g.id, '2026-12-03');
      expect((await allRows()).length, before);
      expect(await goals.watchGoalLogs().first, isEmpty);
    });

    test('new check-ins get a fresh UUID id and UTC timestamps', () async {
      final g = await newGoal();
      await goals.toggleGoalLog(g.id, '2026-12-03');
      final log = (await goals.watchGoalLogs().first).single;
      expect(log.id, matches(RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(log.createdAt.isUtc, isTrue);
      expect(log.updatedAt.isUtc, isTrue);
      expect(log.deletedAt, isNull);
    });

    test('toggling off stamps deletedAt and updatedAt, keeps createdAt',
        () async {
      final g = await newGoal();
      await goals.toggleGoalLog(g.id, '2026-12-03');
      final created = (await allRows()).single;
      await goals.toggleGoalLog(g.id, '2026-12-03');
      final off = (await allRows()).singleWhere((r) => r.deletedAt != null);
      expect(off.deletedAt, isNotNull);
      expect(off.createdAt, created.createdAt);
      expect(off.updatedAt.difference(created.updatedAt).inSeconds >= 0, isTrue);
    });
  });

  group('watchGoalLogs', () {
    test('empty database emits an empty list', () async {
      expect(await goals.watchGoalLogs().first, isEmpty);
    });

    test('emits again after a change', () async {
      final g = await newGoal();
      final next = goals.watchGoalLogs().firstWhere((l) => l.isNotEmpty);
      await goals.toggleGoalLog(g.id, '2026-12-03');
      expect((await next).single.dateKey, '2026-12-03');
    });

    test('ordered by dateKey ascending', () async {
      final g = await newGoal();
      for (final d in ['2026-12-05', '2026-01-02', '2026-12-01']) {
        await goals.toggleGoalLog(g.id, d);
      }
      final live = await goals.watchGoalLogs().first;
      expect(live.map((l) => l.dateKey),
          ['2026-01-02', '2026-12-01', '2026-12-05']);
    });

    test('year and month boundary dateKeys are kept as given', () async {
      final g = await newGoal();
      await goals.toggleGoalLog(g.id, '2027-01-01');
      await goals.toggleGoalLog(g.id, '2026-12-31');
      await goals.toggleGoalLog(g.id, '2028-02-29'); // leap day
      final live = await goals.watchGoalLogs().first;
      expect(live.map((l) => l.dateKey),
          ['2026-12-31', '2027-01-01', '2028-02-29']);
    });
  });

  group('removing a goal', () {
    test('soft-deletes its check-ins and hides them from watchGoalLogs',
        () async {
      final g = await newGoal();
      await goals.toggleGoalLog(g.id, '2026-12-01');
      await goals.toggleGoalLog(g.id, '2026-12-02');
      await goals.remove(g.id);

      expect(await goals.watchGoalLogs().first, isEmpty);
      final rows = await allRows();
      expect(rows.length, 2, reason: 'rows are not hard-deleted');
      expect(rows.every((r) => r.deletedAt != null), isTrue);
    });

    test('removing one goal leaves another goal\'s check-ins alone', () async {
      final a = await newGoal('A');
      final b = await newGoal('B');
      await goals.toggleGoalLog(a.id, '2026-12-01');
      await goals.toggleGoalLog(b.id, '2026-12-01');
      await goals.remove(a.id);

      final live = await goals.watchGoalLogs().first;
      expect(live.length, 1);
      expect(live.single.goalId, b.id);
    });

    test('a removed goal cannot be checked in again after removal', () async {
      final g = await newGoal();
      await goals.remove(g.id);
      await goals.toggleGoalLog(g.id, '2026-12-03');
      expect(await goals.watchGoalLogs().first, isEmpty);
    });

    test('removing a goal still clears note links (regression with logs)',
        () async {
      final g = await newGoal();
      await goals.toggleGoalLog(g.id, '2026-12-03');
      final notes = DriftNotesRepository(db);
      await notes.add(body: 'linked', linkedType: NoteLinkType.goal, linkedId: g.id);
      expect((await db.select(db.notes).get()).single.linkedId, g.id);
      await goals.remove(g.id);
      final note = (await db.select(db.notes).get()).single;
      expect(note.linkedType, isNull);
      expect(note.linkedId, isNull);
    });
  });
}
