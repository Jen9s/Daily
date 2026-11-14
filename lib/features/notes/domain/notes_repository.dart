import 'note.dart';

/// Notes storage. Implementations soft-delete.
abstract class NotesRepository {
  /// Live notes, newest first. Re-emits on every change.
  Stream<List<Note>> watchAll();

  Future<Note> add({
    String? title,
    required String body,
    NoteLinkType? linkedType,
    String? linkedId,
  });

  /// Writes all editable fields of [note] and bumps updatedAt.
  Future<void> update(Note note);

  Future<void> remove(String id);

  /// Autosave for the quick-note sheet.
  /// - [id] null: inserts a new note with a fresh id.
  /// - [id] refers to a live note: updates it (createdAt is kept).
  /// - otherwise (unknown or deleted id): inserts a new note with [id] if it is
  ///   unused, else a fresh id. Returns the note as stored.
  Future<Note> upsert({
    String? id,
    String? title,
    required String body,
    NoteLinkType? linkedType,
    String? linkedId,
  });
}
