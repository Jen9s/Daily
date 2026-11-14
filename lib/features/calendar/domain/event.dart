/// Calendar domain models. Pure Dart (no Flutter imports).
library;

/// Dart-side ValueGetter for nullable copyWith fields: `copyWith(time: () => null)`.
typedef NullableGetter<T> = T Function();

enum EventType {
  event('event'),
  meeting('meeting'),
  birthday('birthday'),
  classes('class'),
  reminder('reminder');

  const EventType(this.value);

  /// Value stored in the database.
  final String value;

  static EventType fromValue(String? value) {
    for (final t in values) {
      if (t.value == value) return t;
    }
    return EventType.event;
  }
}

enum RepeatRule {
  none,
  daily,
  weekly,
  monthly,
  yearly;

  /// Unknown or null values fall back to [none].
  static RepeatRule fromValue(String? value) =>
      values.asNameMap()[value] ?? RepeatRule.none;
}

/// One row per event series. Occurrences are expanded on demand.
class Event {
  const Event({
    required this.id,
    required this.title,
    required this.type,
    required this.date,
    required this.repeat,
    required this.createdAt,
    required this.updatedAt,
    this.time,
    this.notes,
    this.reminderMinutes,
    this.deletedAt,
  });

  final String id;
  final String title;
  final EventType type;

  /// First occurrence, 'YYYY-MM-DD' (local calendar day).
  final String date;

  /// 'HH:MM', or null for an all-day event.
  final String? time;
  final RepeatRule repeat;
  final String? notes;

  /// Minutes before start for notifications; null = no reminder.
  final int? reminderMinutes;

  /// UTC.
  final DateTime createdAt;

  /// UTC.
  final DateTime updatedAt;

  /// UTC; non-null means soft-deleted.
  final DateTime? deletedAt;

  Event copyWith({
    String? id,
    String? title,
    EventType? type,
    String? date,
    NullableGetter<String?>? time,
    RepeatRule? repeat,
    NullableGetter<String?>? notes,
    NullableGetter<int?>? reminderMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
    NullableGetter<DateTime?>? deletedAt,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      date: date ?? this.date,
      time: time != null ? time() : this.time,
      repeat: repeat ?? this.repeat,
      notes: notes != null ? notes() : this.notes,
      reminderMinutes: reminderMinutes != null
          ? reminderMinutes()
          : this.reminderMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }
}

/// A concrete occurrence of an [Event] on [dateKey] ('YYYY-MM-DD').
class EventOccurrence {
  const EventOccurrence({required this.event, required this.dateKey});

  final Event event;
  final String dateKey;
}
