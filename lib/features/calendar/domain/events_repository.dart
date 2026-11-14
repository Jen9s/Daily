import 'event.dart';

/// Event series storage. Implementations must soft-delete and keep timestamps in UTC.
abstract class EventsRepository {
  /// Live (non-deleted) events. Re-emits on every change.
  Stream<List<Event>> watchAll();

  Future<Event> add({
    required String title,
    required EventType type,
    required String date,
    String? time,
    RepeatRule repeat = RepeatRule.none,
    String? notes,
    int? reminderMinutes,
  });

  /// Writes all editable fields of [event] and bumps updatedAt.
  Future<void> update(Event event);

  /// Soft delete. Clears the link on notes attached to this event.
  Future<void> remove(String id);
}
