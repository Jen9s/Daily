import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ids.dart';
import '../domain/event.dart';
import '../domain/events_repository.dart';

class DriftEventsRepository implements EventsRepository {
  DriftEventsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Event>> watchAll() {
    final query = _db.select(_db.events)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.date), (t) => OrderingTerm.asc(t.time)]);
    return query.watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  @override
  Future<Event> add({
    required String title,
    required EventType type,
    required String date,
    String? time,
    RepeatRule repeat = RepeatRule.none,
    String? notes,
    int? reminderMinutes,
  }) async {
    final now = nowUtc();
    final id = newId();
    await _db.into(_db.events).insert(
          EventsCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            title: title,
            type: type.value,
            date: date,
            time: Value<String?>(time),
            repeat: repeat.name,
            notes: Value<String?>(notes),
            reminderMinutes: Value<int?>(reminderMinutes),
          ),
        );
    final row = await (_db.select(_db.events)..where((t) => t.id.equals(id))).getSingle();
    return _toDomain(row);
  }

  @override
  Future<void> update(Event event) {
    return (_db.update(_db.events)
          ..where((t) => t.id.equals(event.id) & t.deletedAt.isNull()))
        .write(
      EventsCompanion(
        title: Value(event.title),
        type: Value(event.type.value),
        date: Value(event.date),
        time: Value<String?>(event.time),
        repeat: Value(event.repeat.name),
        notes: Value<String?>(event.notes),
        reminderMinutes: Value<int?>(event.reminderMinutes),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  @override
  Future<void> remove(String id) {
    return _db.transaction(() async {
      final now = nowUtc();
      await (_db.update(_db.events)
            ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
          .write(EventsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      await _db.clearNoteLinks(NoteLinkTypes.event, id, now);
    });
  }

  Event _toDomain(EventRow r) {
    return Event(
      id: r.id,
      title: r.title,
      type: EventType.fromValue(r.type),
      date: r.date,
      time: r.time,
      repeat: RepeatRule.fromValue(r.repeat),
      notes: r.notes,
      reminderMinutes: r.reminderMinutes,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }
}
