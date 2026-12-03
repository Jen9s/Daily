import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ids.dart';
import '../domain/goal.dart';
import '../domain/goal_log.dart';
import '../domain/goals_repository.dart';

class DriftGoalsRepository implements GoalsRepository {
  DriftGoalsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<GoalLog>> watchGoalLogs() {
    final query = _db.select(_db.goalLogs)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.dateKey),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(_goalLogToDomain).toList(growable: false));
  }

  @override
  Future<void> toggleGoalLog(String goalId, String dateKey) {
    return _db.transaction(() async {
      final goal = await (_db.select(_db.goals)
            ..where((t) => t.id.equals(goalId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (goal == null) return;

      final now = nowUtc();
      final existing = await (_db.select(_db.goalLogs)
            ..where((t) =>
                t.goalId.equals(goalId) &
                t.dateKey.equals(dateKey) &
                t.deletedAt.isNull()))
          .getSingleOrNull();
      if (existing != null) {
        await (_db.update(_db.goalLogs)..where((t) => t.id.equals(existing.id)))
            .write(GoalLogsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      } else {
        await _db.into(_db.goalLogs).insert(
              GoalLogsCompanion.insert(
                id: newId(),
                createdAt: now,
                updatedAt: now,
                goalId: goalId,
                dateKey: dateKey,
              ),
            );
      }
    });
  }

  @override
  Stream<List<Goal>> watchAll() {
    final query = _db.select(_db.goals)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch().map((rows) => rows.map(_goalToDomain).toList(growable: false));
  }

  @override
  Stream<List<Milestone>> watchMilestones() {
    final query = _db.select(_db.milestones)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return query.watch().map((rows) => rows.map(_milestoneToDomain).toList(growable: false));
  }

  @override
  Future<Goal> add({
    required String title,
    required GoalSize size,
    String? deadline,
    GoalMode mode = GoalMode.manual,
    int manualProgress = 0,
    String? habitId,
    int? target,
  }) async {
    final now = nowUtc();
    final id = newId();
    await _db.into(_db.goals).insert(
          GoalsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            title: title,
            size: size.name,
            deadline: Value<String?>(deadline),
            mode: mode.name,
            manualProgress: manualProgress,
            habitId: Value<String?>(habitId),
            target: Value<int?>(target),
          ),
        );
    final row = await (_db.select(_db.goals)..where((t) => t.id.equals(id))).getSingle();
    return _goalToDomain(row);
  }

  @override
  Future<void> update(Goal goal) {
    return (_db.update(_db.goals)
          ..where((t) => t.id.equals(goal.id) & t.deletedAt.isNull()))
        .write(
      GoalsCompanion(
        title: Value(goal.title),
        size: Value(goal.size.name),
        deadline: Value<String?>(goal.deadline),
        mode: Value(goal.mode.name),
        manualProgress: Value(goal.manualProgress),
        habitId: Value<String?>(goal.habitId),
        target: Value<int?>(goal.target),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  @override
  Future<void> remove(String id) {
    return _db.transaction(() async {
      final now = nowUtc();
      await (_db.update(_db.goals)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
          .write(GoalsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await (_db.update(_db.milestones)
            ..where((t) => t.goalId.equals(id) & t.deletedAt.isNull()))
          .write(MilestonesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await (_db.update(_db.goalLogs)
            ..where((t) => t.goalId.equals(id) & t.deletedAt.isNull()))
          .write(GoalLogsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await _db.clearNoteLinks(NoteLinkTypes.goal, id, now);
    });
  }

  @override
  Future<Milestone> addMilestone({
    required String goalId,
    required String title,
    String? deadline,
    int? sortOrder,
  }) async {
    final now = nowUtc();
    final goal = await (_db.select(_db.goals)
          ..where((t) => t.id.equals(goalId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (goal == null) throw StateError('goal not found');
    final id = newId();
    final order = sortOrder ?? await _nextMilestoneOrder(goalId);
    await _db.into(_db.milestones).insert(
          MilestonesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            goalId: goalId,
            title: title,
            done: false,
            deadline: Value<String?>(deadline),
            sortOrder: order,
          ),
        );
    final row = await (_db.select(_db.milestones)..where((t) => t.id.equals(id))).getSingle();
    return _milestoneToDomain(row);
  }

  @override
  Future<void> updateMilestone(Milestone milestone) {
    return (_db.update(_db.milestones)
          ..where((t) => t.id.equals(milestone.id) & t.deletedAt.isNull()))
        .write(
      MilestonesCompanion(
        goalId: Value(milestone.goalId),
        title: Value(milestone.title),
        done: Value(milestone.done),
        deadline: Value<String?>(milestone.deadline),
        sortOrder: Value(milestone.sortOrder),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  @override
  Future<void> removeMilestone(String id) {
    final now = nowUtc();
    return (_db.update(_db.milestones)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .write(MilestonesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
  }

  Future<int> _nextMilestoneOrder(String goalId) async {
    final rows = await (_db.select(_db.milestones)
          ..where((t) => t.goalId.equals(goalId) & t.deletedAt.isNull()))
        .get();
    if (rows.isEmpty) return 0;
    return rows.map((r) => r.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
  }

  Goal _goalToDomain(GoalRow r) {
    return Goal(
      id: r.id,
      title: r.title,
      size: GoalSize.fromValue(r.size),
      deadline: r.deadline,
      mode: GoalMode.fromValue(r.mode),
      manualProgress: r.manualProgress,
      habitId: r.habitId,
      target: r.target,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }

  Milestone _milestoneToDomain(MilestoneRow r) {
    return Milestone(
      id: r.id,
      goalId: r.goalId,
      title: r.title,
      done: r.done,
      deadline: r.deadline,
      sortOrder: r.sortOrder,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }

  GoalLog _goalLogToDomain(GoalLogRow r) {
    return GoalLog(
      id: r.id,
      goalId: r.goalId,
      dateKey: r.dateKey,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }
}
