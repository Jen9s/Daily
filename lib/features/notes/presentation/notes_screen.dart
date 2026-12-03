import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../habits/presentation/habit_icon.dart';
import '../domain/note.dart';
import 'note_editor.dart';

/// Notes tab: search, list of notes (newest updated first), tap a card to edit.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchC = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  void _setQuery(String value) => setState(() => _query = value);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final all = ref.watch(notesProvider).value;
    final shown = all == null ? const <Note>[] : filterNotes(all, _query);

    return ListView(
      padding: pagePadding,
      children: [
        PageHeader(
          title: l.navNotes,
          action: FilledButton(onPressed: () => showNoteEditor(context), child: Text(l.notesAdd)),
        ),
        _SearchField(controller: _searchC, query: _query, onChanged: _setQuery),
        if (all == null)
          const SizedBox.shrink()
        else if (all.isEmpty)
          EmptyHint(l.notesEmpty)
        else if (shown.isEmpty)
          EmptyHint(l.notesNoResults)
        else
          for (final note in shown) _NoteCard(note: note),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.query, required this.onChanged});

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final pill = OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none);

    void clear() {
      controller.clear();
      onChanged('');
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: l.notesSearch,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(tooltip: l.notesClear, icon: const Icon(Icons.close_rounded), onPressed: clear),
          filled: true,
          fillColor: scheme.surfaceContainer,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: pill,
          enabledBorder: pill,
          focusedBorder: pill,
        ),
      ),
    );
  }
}

class _NoteCard extends ConsumerWidget {
  const _NoteCard({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();

    final local = note.updatedAt.toLocal();
    final isToday = toDateKey(local) == ref.watch(todayKeyProvider);
    final date = DateFormat.MMMd(locale).format(local);
    final dateLabel = isToday ? '$date · ${DateFormat.Hm(locale).format(local)}' : date;

    final preview = notePreview(note);
    final link = _linkLabel(ref, l);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: [BoxShadow(color: scheme.shadow, blurRadius: 12, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showNoteEditor(context, note: note),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  noteDisplayTitle(note, fallback: l.commonUntitled),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(color: p.muted, height: 1.35),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (link != null) ...[
                      const SizedBox(width: 8),
                      Flexible(child: _LinkPill(label: link)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Name of the linked event / habit / goal, or the "deleted" label when the
  /// target no longer exists. Null when there is no link or the lists are still loading.
  _LinkLabel? _linkLabel(WidgetRef ref, AppLocalizations l) {
    final type = note.linkedType;
    final id = note.linkedId;
    if (type == null || id == null) return null;

    switch (type) {
      case NoteLinkType.event:
        final events = ref.watch(eventsProvider).value;
        if (events == null) return null;
        for (final e in events) {
          if (e.id == id) return _LinkLabel(e.title.trim().isEmpty ? l.commonUntitled : e.title);
        }
        return _LinkLabel(l.notesLinkedMissing);
      case NoteLinkType.habit:
        final habits = ref.watch(habitsProvider).value;
        if (habits == null) return null;
        for (final h in habits) {
          if (h.id == id) {
            return _LinkLabel(h.name.trim(), icon: h.icon.isEmpty ? null : h.icon);
          }
        }
        return _LinkLabel(l.notesLinkedMissing);
      case NoteLinkType.goal:
        final goals = ref.watch(goalsProvider).value;
        if (goals == null) return null;
        for (final g in goals) {
          if (g.id == id) return _LinkLabel(g.title.trim().isEmpty ? l.commonUntitled : g.title);
        }
        return _LinkLabel(l.notesLinkedMissing);
    }
  }
}

/// Display label of a linked item; [icon] is a habit icon (emoji or CS2 badge) shown before the text.
class _LinkLabel {
  const _LinkLabel(this.text, {this.icon});

  final String text;
  final String? icon;
}

class _LinkPill extends StatelessWidget {
  const _LinkPill({required this.label});

  final _LinkLabel label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = TextStyle(color: p.accentText, fontSize: 12, fontWeight: FontWeight.w700);
    final icon = label.icon;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🔗 ', style: style),
          if (icon != null) ...[
            HabitIcon(icon: icon, size: 14),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}
