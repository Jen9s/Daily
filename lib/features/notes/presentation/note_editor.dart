import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../habits/presentation/habit_icon.dart';
import '../domain/note.dart';

// ---------------------------------------------------------------------------
// Pure note-text helpers (no Flutter types).
// ---------------------------------------------------------------------------

List<String> _nonBlankLines(String body) =>
    body.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList(growable: false);

/// Title shown for a note: its title, else the first non-blank body line, else [fallback].
String noteDisplayTitle(Note note, {required String fallback}) {
  final title = note.title?.trim();
  if (title != null && title.isNotEmpty) return title;
  final lines = _nonBlankLines(note.body);
  return lines.isEmpty ? fallback : lines.first;
}

/// Body text shown under the title, whitespace-collapsed. Without a title the
/// first body line is the title, so the preview starts from the second line.
String notePreview(Note note) {
  final hasTitle = note.title?.trim().isNotEmpty ?? false;
  final lines = _nonBlankLines(note.body);
  return (hasTitle ? lines : lines.skip(1)).join(' ');
}

/// Notes whose title or body contains [query] (case-insensitive). Blank query = all.
List<Note> filterNotes(List<Note> notes, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return notes;
  return notes.where((n) => '${n.title ?? ''} ${n.body}'.toLowerCase().contains(q)).toList(growable: false);
}

// ---------------------------------------------------------------------------
// Editor sheet.
// ---------------------------------------------------------------------------

/// Opens the note editor for a new note ([note] null) or an existing one.
///
/// Built on showModalBottomSheet rather than showFormSheet: Flutter's bottom
/// sheet drag-dismiss calls Navigator.pop directly and skips PopScope, so
/// swipe-down would lose unsaved text. Drag and scrim taps are therefore
/// disabled; Cancel, Done-by-back and the system back button all ask first.
Future<void> showNoteEditor(BuildContext context, {Note? note}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true, // above the shell's note button and tab bar
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    isDismissible: false,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: NoteEditor(note: note),
      ),
    ),
  );
}

class NoteEditor extends ConsumerStatefulWidget {
  const NoteEditor({super.key, this.note});

  /// Null when creating a new note.
  final Note? note;

  @override
  ConsumerState<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends ConsumerState<NoteEditor> {
  late final TextEditingController _titleC = TextEditingController(text: widget.note?.title ?? '');
  late final TextEditingController _bodyC = TextEditingController(text: widget.note?.body ?? '');
  NoteLinkType? _linkType;
  String? _linkId;

  @override
  void initState() {
    super.initState();
    _linkType = widget.note?.linkedType;
    _linkId = widget.note?.linkedId;
  }

  @override
  void dispose() {
    _titleC.dispose();
    _bodyC.dispose();
    super.dispose();
  }

  bool get _isDirty {
    final n = widget.note;
    return _titleC.text != (n?.title ?? '') ||
        _bodyC.text != (n?.body ?? '') ||
        _linkType != n?.linkedType ||
        _linkId != n?.linkedId;
  }

  /// Closes the editor, asking first when there are unsaved changes.
  Future<void> _requestClose() async {
    if (_isDirty) {
      final discard = await confirmDiscard(context);
      if (!discard || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final title = _titleC.text.trim();
    final body = _bodyC.text;
    final navigator = Navigator.of(context);
    // Nothing to keep: close without creating or changing anything.
    if (body.trim().isEmpty && title.isEmpty) {
      navigator.pop();
      return;
    }

    final linkId = _linkId;
    final linkType = linkId == null ? null : _linkType;
    final repo = ref.read(notesRepositoryProvider);
    final existing = widget.note;
    if (existing == null) {
      await repo.add(
        title: title.isEmpty ? null : title,
        body: body,
        linkedType: linkType,
        linkedId: linkId,
      );
    } else {
      await repo.update(
        existing.copyWith(
          title: () => title.isEmpty ? null : title,
          body: body,
          linkedType: () => linkType,
          linkedId: () => linkId,
        ),
      );
    }
    if (mounted) navigator.pop();
  }

  Future<void> _delete(AppLocalizations l) async {
    final note = widget.note;
    if (note == null) return;
    final ok = await confirmDelete(context, noteDisplayTitle(note, fallback: l.commonUntitled));
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    await ref.read(notesRepositoryProvider).remove(note.id);
    if (mounted) navigator.pop();
  }

  /// Entries of the second dropdown: the items of the chosen link type.
  List<DropdownMenuEntry<String>> _itemEntries(AppLocalizations l) {
    switch (_linkType) {
      case null:
        return const [];
      case NoteLinkType.event:
        final events = ref.watch(eventsProvider).value ?? const [];
        return [
          for (final e in events)
            DropdownMenuEntry(value: e.id, label: e.title.trim().isEmpty ? l.commonUntitled : e.title),
        ];
      case NoteLinkType.habit:
        final habits = ref.watch(habitsProvider).value ?? const [];
        return [
          for (final h in habits) DropdownMenuEntry(value: h.id, label: '${habitIconText(h.icon)} ${h.name}'.trim()),
        ];
      case NoteLinkType.goal:
        final goals = ref.watch(goalsProvider).value ?? const [];
        return [
          for (final g in goals)
            DropdownMenuEntry(value: g.id, label: g.title.trim().isEmpty ? l.commonUntitled : g.title),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isNew = widget.note == null;
    final itemEntries = _itemEntries(l);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isNew ? l.notesNewTitle : l.notesEditTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleC,
            maxLines: 1,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l.notesTitle),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyC,
            autofocus: isNew,
            minLines: 6,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l.notesBody, alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          DropdownMenu<NoteLinkType?>(
            initialSelection: _linkType,
            label: Text(l.notesLink),
            expandedInsets: EdgeInsets.zero,
            dropdownMenuEntries: [
              DropdownMenuEntry<NoteLinkType?>(value: null, label: l.commonNone),
              DropdownMenuEntry<NoteLinkType?>(value: NoteLinkType.event, label: l.notesLinkEvent),
              DropdownMenuEntry<NoteLinkType?>(value: NoteLinkType.habit, label: l.notesLinkHabit),
              DropdownMenuEntry<NoteLinkType?>(value: NoteLinkType.goal, label: l.notesLinkGoal),
            ],
            onSelected: (type) => setState(() {
              _linkType = type;
              _linkId = null;
            }),
          ),
          if (_linkType != null) ...[
            const SizedBox(height: 12),
            DropdownMenu<String>(
              // Rebuilt when the type changes so the item field starts empty.
              key: ValueKey(_linkType),
              initialSelection: _linkId,
              label: Text(l.notesLinkItem),
              expandedInsets: EdgeInsets.zero,
              enabled: itemEntries.isNotEmpty,
              dropdownMenuEntries: itemEntries,
              onSelected: (id) => setState(() => _linkId = id),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              if (!isNew)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                  onPressed: () => _delete(l),
                  child: Text(l.commonDelete),
                ),
              TextButton(onPressed: _requestClose, child: Text(l.commonCancel)),
              FilledButton(onPressed: _save, child: Text(l.commonSave)),
            ],
          ),
        ],
      ),
    );
  }
}
