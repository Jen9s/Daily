import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/ids.dart';
import '../domain/note.dart';
import '../domain/notes_repository.dart';

class DriftNotesRepository implements NotesRepository {
  DriftNotesRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Note>> watchAll() {
    final query = _db.select(_db.notes)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch().map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  @override
  Future<Note> add({
    String? title,
    required String body,
    NoteLinkType? linkedType,
    String? linkedId,
  }) async {
    final now = nowUtc();
    final id = newId();
    await _insert(
      id: id,
      now: now,
      title: title,
      body: body,
      linkedType: linkedType,
      linkedId: linkedId,
    );
    return _getById(id);
  }

  @override
  Future<void> update(Note note) {
    return (_db.update(_db.notes)
          ..where((t) => t.id.equals(note.id) & t.deletedAt.isNull()))
        .write(
      NotesCompanion(
        title: Value<String?>(note.title),
        body: Value(note.body),
        linkedType: Value<String?>(note.linkedType?.name),
        linkedId: Value<String?>(note.linkedId),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  @override
  Future<void> remove(String id) {
    final now = nowUtc();
    return (_db.update(_db.notes)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .write(NotesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
  }

  @override
  Future<Note> upsert({
    String? id,
    String? title,
    required String body,
    NoteLinkType? linkedType,
    String? linkedId,
  }) async {
    if (id == null) {
      return add(
        title: title,
        body: body,
        linkedType: linkedType,
        linkedId: linkedId,
      );
    }

    final existing = await (_db.select(_db.notes)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null && existing.deletedAt == null) {
      final now = nowUtc();
      await (_db.update(_db.notes)..where((t) => t.id.equals(id))).write(
        NotesCompanion(
          title: Value<String?>(title),
          body: Value(body),
          linkedType: Value<String?>(linkedType?.name),
          linkedId: Value<String?>(linkedId),
          updatedAt: Value(now),
        ),
      );
      return _getById(id);
    }

    // Unknown id, or the note was deleted: never revive it, insert a new one.
    final newNoteId = existing == null ? id : newId();
    final now = nowUtc();
    await _insert(
      id: newNoteId,
      now: now,
      title: title,
      body: body,
      linkedType: linkedType,
      linkedId: linkedId,
    );
    return _getById(newNoteId);
  }

  Future<void> _insert({
    required String id,
    required DateTime now,
    required String? title,
    required String body,
    required NoteLinkType? linkedType,
    required String? linkedId,
  }) {
    return _db.into(_db.notes).insert(
          NotesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            title: Value<String?>(title),
            body: body,
            linkedType: Value<String?>(linkedType?.name),
            linkedId: Value<String?>(linkedId),
          ),
        );
  }

  Future<Note> _getById(String id) async {
    final row = await (_db.select(_db.notes)..where((t) => t.id.equals(id))).getSingle();
    return _toDomain(row);
  }

  Note _toDomain(NoteRow r) {
    return Note(
      id: r.id,
      title: r.title,
      body: r.body,
      linkedType: NoteLinkType.fromValue(r.linkedType),
      linkedId: r.linkedId,
      createdAt: r.createdAt.toUtc(),
      updatedAt: r.updatedAt.toUtc(),
      deletedAt: r.deletedAt?.toUtc(),
    );
  }
}
