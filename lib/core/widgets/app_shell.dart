import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/notes/presentation/quick_note_sheet.dart';
import '../../l10n/app_localizations.dart';
import '../locale_controller.dart';
import 'daily_logo.dart';

/// Scaffold shared by all tabs: logo header with language toggle, bottom navigation,
/// and the quick-note button that is available on every screen.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final current = Localizations.localeOf(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const DailyLogo(height: 26),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: l.langToggle,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(52, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  backgroundColor: scheme.surfaceContainerHigh,
                  foregroundColor: scheme.onSurface,
                ),
                onPressed: () => ref.read(localeProvider.notifier).toggle(current),
                child: Text(current.languageCode.toUpperCase()),
              ),
            ),
          ),
        ],
      ),
      body: shell,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'quick-note',
        onPressed: () => showQuickNoteSheet(context),
        icon: const Icon(Icons.edit_note_rounded),
        label: Text(l.fabNote.replaceFirst('+', '').trim()),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.wb_sunny_outlined), selectedIcon: const Icon(Icons.wb_sunny_rounded), label: l.navToday),
          NavigationDestination(icon: const Icon(Icons.calendar_month_outlined), selectedIcon: const Icon(Icons.calendar_month_rounded), label: l.navCalendar),
          NavigationDestination(icon: const Icon(Icons.check_circle_outline_rounded), selectedIcon: const Icon(Icons.check_circle_rounded), label: l.navHabits),
          NavigationDestination(icon: const Icon(Icons.flag_outlined), selectedIcon: const Icon(Icons.flag_rounded), label: l.navGoals),
          NavigationDestination(icon: const Icon(Icons.sticky_note_2_outlined), selectedIcon: const Icon(Icons.sticky_note_2_rounded), label: l.navNotes),
        ],
      ),
    );
  }
}
