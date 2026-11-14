/// Habit domain models. Pure Dart (no Flutter imports).
library;

import '../../calendar/domain/event.dart' show NullableGetter;

enum ScheduleType {
  daily,
  weekdays;

  static ScheduleType fromValue(String? value) =>
      values.asNameMap()[value] ?? ScheduleType.daily;
}

class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.icon,
    required this.scheduleType,
    required this.weekdays,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String name;

  /// Emoji.
  final String icon;
  final ScheduleType scheduleType;

  /// Used when [scheduleType] is [ScheduleType.weekdays].
  /// Values 1..7 with DateTime.weekday convention (1 = Monday ... 7 = Sunday).
  final List<int> weekdays;
  final int sortOrder;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  Habit copyWith({
    String? id,
    String? name,
    String? icon,
    ScheduleType? scheduleType,
    List<int>? weekdays,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    NullableGetter<DateTime?>? deletedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      scheduleType: scheduleType ?? this.scheduleType,
      weekdays: weekdays ?? this.weekdays,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}

/// One completed day for a habit. At most one live log per (habitId, dateKey).
class HabitLog {
  const HabitLog({
    required this.id,
    required this.habitId,
    required this.dateKey,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String habitId;

  /// 'YYYY-MM-DD' (local calendar day).
  final String dateKey;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  HabitLog copyWith({
    String? id,
    String? habitId,
    String? dateKey,
    DateTime? createdAt,
    DateTime? updatedAt,
    NullableGetter<DateTime?>? deletedAt,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      dateKey: dateKey ?? this.dateKey,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}
