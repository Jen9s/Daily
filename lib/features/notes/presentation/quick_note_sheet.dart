import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/notes_repository.dart';

const _autosaveDelay = Duration(milliseconds: 400);

/// Opens the autosaving quick-note bottom sheet.
Future<void> showQuickNoteSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true, // above the shell's note button and tab bar
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: const _QuickNoteSheet(),
    ),
  );
}

/// Writes one quick note. Writes run one after another, so the first autosave
/// creates the note exactly once and later saves update that same note.
class _QuickNoteWriter {
  _QuickNoteWriter(this._repo);

  final NotesRepository _repo;

  /// Id of the note created by this sheet, null until the first non-blank save.
  String? _id;

  /// Last text that was successfully written.
  String _lastWritten = '';

  Future<void> _queue = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() job) {
    final next = _queue.then<void>((_) => job());
    _queue = next.then<void>((_) {}, onError: (_) {});
    return next;
  }

  /// Autosave of the current text.
  Future<void> save(String text) => _enqueue(() => _write(text));

  /// Final flush when the sheet closes. A blank text removes the note this
  /// sheet created (if any); otherwise the pending text is written.
  Future<void> close(String text) => _enqueue(() async {
        if (text.trim().isEmpty) {
          final created = _id;
          _id = null;
          if (created != null) await _repo.remove(created);
          return;
        }
        if (_id == null || text != _lastWritten) await _write(text);
      });

  Future<void> _write(String text) async {
    if (_id == null && text.trim().isEmpty) {
      _lastWritten = text;
      return;
    }
    if (_id != null && text == _lastWritten) return;
    final note = await _repo.upsert(id: _id, body: text);
    _id = note.id;
    _lastWritten = text;
  }
}

enum _SaveStatus { idle, saving, saved }

class _QuickNoteSheet extends ConsumerStatefulWidget {
  const _QuickNoteSheet();

  @override
  ConsumerState<_QuickNoteSheet> createState() => _QuickNoteSheetState();
}

class _QuickNoteSheetState extends ConsumerState<_QuickNoteSheet> {
  final _controller = TextEditingController();
  late final _QuickNoteWriter _writer;
  Timer? _debounce;
  _SaveStatus _status = _SaveStatus.idle;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    // Captured here so the final flush can still run after the widget is disposed.
    _writer = _QuickNoteWriter(ref.read(notesRepositoryProvider));
  }

  @override
  void dispose() {
    _finish();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    if (_status != _SaveStatus.saving) setState(() => _status = _SaveStatus.saving);
    _debounce = Timer(_autosaveDelay, _runAutosave);
  }

  Future<void> _runAutosave() async {
    _debounce = null;
    try {
      await _writer.save(_controller.text);
    } catch (_) {
      // The text stays in the field; the next keystroke or the close flush retries.
      if (mounted) setState(() => _status = _SaveStatus.idle);
      return;
    }
    // Still "saving" if the user typed again while this write was running.
    if (mounted && _debounce == null) setState(() => _status = _SaveStatus.saved);
  }

  /// Flushes the pending text immediately. Runs once, on any close.
  Future<void> _finish() {
    if (_finished) return Future<void>.value();
    _finished = true;
    _debounce?.cancel();
    _debounce = null;
    return _writer.close(_controller.text).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final statusText = switch (_status) {
      _SaveStatus.idle => l.quickIdle,
      _SaveStatus.saving => l.quickSaving,
      _SaveStatus.saved => l.quickSaved,
    };

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _finish();
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.quickTitle, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 2),
            Text(
              statusText,
              style: TextStyle(color: p.muted, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 6,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              onChanged: _onChanged,
              style: const TextStyle(fontSize: 19, height: 1.4),
              decoration: InputDecoration(
                hintText: l.quickPlaceholder,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.quickDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
