import 'goal.dart';
import 'goal_log.dart';

/// Goals and their milestones. Implementations soft-delete.
abstract class GoalsRepository {
  /// Live goals. Re-emits on every change.
  Stream<List<Goal>> watchAll();

  /// Live milestones of all goals (filter by goalId in the caller).
  Stream<List<Milestone>> watchMilestones();

  /// Live daily check-ins of all goals.
  Stream<List<GoalLog>> watchGoalLogs();

  Future<Goal> add({
    required String title,
    required GoalSize size,
    String? deadline,
    GoalMode mode = GoalMode.manual,
    int manualProgress = 0,
    String? habitId,
    int? target,
  });

  /// Writes all editable fields of [goal] and bumps updatedAt.
  Future<void> update(Goal goal);

  /// Soft delete. Also soft-deletes its milestones and check-ins and clears
  /// links on notes pointing at it.
  Future<void> remove(String id);

  /// Toggles the check-in of [goalId] on [dateKey]: soft-deletes it when
  /// present, inserts it when absent. No-op if the goal is missing or deleted.
  Future<void> toggleGoalLog(String goalId, String dateKey);

  /// [sortOrder] defaults to after the last milestone of the goal.
  Future<Milestone> addMilestone({
    required String goalId,
    required String title,
    String? deadline,
    int? sortOrder,
  });

  /// Writes all editable fields of [milestone] (including done) and bumps updatedAt.
  Future<void> updateMilestone(Milestone milestone);

  Future<void> removeMilestone(String id);
}
