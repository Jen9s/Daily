/// Work-time record for one local calendar day. Pure Dart (no Flutter imports).
library;

class WorkDay {
  const WorkDay({
    required this.id,
    required this.dateKey,
    required this.createdAt,
    required this.updatedAt,
    this.arrivedAt,
    this.leftAt,
    this.deletedAt,
  });

  final String id;

  /// 'YYYY-MM-DD' (local calendar day).
  final String dateKey;

  /// UTC instant of arrival, or null.
  final DateTime? arrivedAt;

  /// UTC instant of departure, or null.
  final DateTime? leftAt;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  WorkDay copyWith({
    String? id,
    String? dateKey,
    DateTime? Function()? arrivedAt,
    DateTime? Function()? leftAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? Function()? deletedAt,
  }) {
    return WorkDay(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      arrivedAt: arrivedAt != null ? arrivedAt() : this.arrivedAt,
      leftAt: leftAt != null ? leftAt() : this.leftAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}
