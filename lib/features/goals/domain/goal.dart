/// Goal domain models. Pure Dart (no Flutter imports).
library;

import '../../calendar/domain/event.dart' show NullableGetter;

enum GoalSize {
  big,
  small;

  static GoalSize fromValue(String? value) =>
      values.asNameMap()[value] ?? GoalSize.small;
}

/// How progress is computed. See goal_logic.dart.
enum GoalMode {
  manual,
  milestones,
  habit;

  static GoalMode fromValue(String? value) =>
      values.asNameMap()[value] ?? GoalMode.manual;
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.size,
    required this.mode,
    required this.manualProgress,
    required this.createdAt,
    required this.updatedAt,
    this.deadline,
    this.habitId,
    this.target,
    this.deletedAt,
  });

  final String id;
  final String title;
  final GoalSize size;

  /// 'YYYY-MM-DD' or null.
  final String? deadline;
  final GoalMode mode;

  /// 0..100, used when [mode] is [GoalMode.manual].
  final int manualProgress;

  /// Linked habit, used when [mode] is [GoalMode.habit].
  final String? habitId;

  /// Check-in count to reach, used when [mode] is [GoalMode.habit].
  final int? target;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  Goal copyWith({
    String? id,
    String? title,
    GoalSize? size,
    NullableGetter<String?>? deadline,
    GoalMode? mode,
    int? manualProgress,
    NullableGetter<String?>? habitId,
    NullableGetter<int?>? target,
    DateTime? createdAt,
    DateTime? updatedAt,
    NullableGetter<DateTime?>? deletedAt,
  }) {
    return Goal(
      id: id ?? this.id,
      title: title ?? this.title,
      size: size ?? this.size,
      deadline: deadline != null ? deadline() : this.deadline,
      mode: mode ?? this.mode,
      manualProgress: manualProgress ?? this.manualProgress,
      habitId: habitId != null ? habitId() : this.habitId,
      target: target != null ? target() : this.target,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}

class Milestone {
  const Milestone({
    required this.id,
    required this.goalId,
    required this.title,
    required this.done,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.deadline,
    this.deletedAt,
  });

  final String id;
  final String goalId;
  final String title;
  final bool done;

  /// 'YYYY-MM-DD' or null.
  final String? deadline;
  final int sortOrder;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  Milestone copyWith({
    String? id,
    String? goalId,
    String? title,
    bool? done,
    NullableGetter<String?>? deadline,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    NullableGetter<DateTime?>? deletedAt,
  }) {
    return Milestone(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      title: title ?? this.title,
      done: done ?? this.done,
      deadline: deadline != null ? deadline() : this.deadline,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}
