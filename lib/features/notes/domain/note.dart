/// Note domain model. Pure Dart (no Flutter imports).
library;

import '../../calendar/domain/event.dart' show NullableGetter;

enum NoteLinkType {
  event,
  habit,
  goal;

  static NoteLinkType? fromValue(String? value) =>
      value == null ? null : values.asNameMap()[value];
}

class Note {
  const Note({
    required this.id,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
    this.title,
    this.linkedType,
    this.linkedId,
    this.deletedAt,
  });

  final String id;

  /// Optional title; plain text.
  final String? title;

  /// Plain text (no markdown).
  final String body;

  /// Optional link to an event, habit or goal.
  final NoteLinkType? linkedType;
  final String? linkedId;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  Note copyWith({
    String? id,
    NullableGetter<String?>? title,
    String? body,
    NullableGetter<NoteLinkType?>? linkedType,
    NullableGetter<String?>? linkedId,
    DateTime? createdAt,
    DateTime? updatedAt,
    NullableGetter<DateTime?>? deletedAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title != null ? title() : this.title,
      body: body ?? this.body,
      linkedType: linkedType != null ? linkedType() : this.linkedType,
      linkedId: linkedId != null ? linkedId() : this.linkedId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}
