/// Daily check-in for a goal. Pure Dart (no Flutter imports).
library;

class GoalLog {
  const GoalLog({
    required this.id,
    required this.goalId,
    required this.dateKey,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String goalId;

  /// 'YYYY-MM-DD' (local calendar day).
  final String dateKey;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;
}
