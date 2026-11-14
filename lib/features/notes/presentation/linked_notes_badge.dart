import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/note.dart';

/// Small muted "📝 N" pill with the number of live notes linked to an
/// event, habit or goal. Renders nothing when no notes are linked.
class LinkedNotesBadge extends ConsumerWidget {
  const LinkedNotesBadge({super.key, required this.type, required this.id});

  final NoteLinkType type;

  /// Id of the linked event, habit or goal.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesProvider).value ?? const <Note>[];
    final count = notes.where((n) => n.linkedType == type && n.linkedId == id).length;
    if (count == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '📝 $count',
        style: TextStyle(color: context.palette.muted, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
