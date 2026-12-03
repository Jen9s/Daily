/// One away-from-desk break during a work day. Pure Dart (no Flutter imports).
library;

class WorkBreak {
  const WorkBreak({
    required this.id,
    required this.dateKey,
    required this.startAt,
    required this.createdAt,
    required this.updatedAt,
    this.endAt,
    this.deletedAt,
  });

  final String id;

  /// 'YYYY-MM-DD' (local calendar day the break belongs to).
  final String dateKey;

  /// UTC instant the user stepped away.
  final DateTime startAt;

  /// UTC instant the user came back, or null while the break is open.
  final DateTime? endAt;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  bool get isOpen => endAt == null;

  WorkBreak copyWith({
    String? id,
    String? dateKey,
    DateTime? startAt,
    DateTime? Function()? endAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? Function()? deletedAt,
  }) {
    return WorkBreak(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      startAt: startAt ?? this.startAt,
      endAt: endAt != null ? endAt() : this.endAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}
