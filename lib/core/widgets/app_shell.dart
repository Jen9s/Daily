import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/notes/presentation/quick_note_sheet.dart';
import '../../l10n/app_localizations.dart';
import '../locale_controller.dart';
import 'daily_logo.dart';

/// Scaffold shared by all tabs: logo header with language toggle, bottom navigation,
/// and the quick-note button that is available on every screen.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// The note button slides away while scrolling down (so it doesn't cover list
  /// content such as "Edit" buttons) and comes back when scrolling up.
  bool _fabVisible = true;

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final show = switch (n.direction) {
      ScrollDirection.reverse => false, // finger moves up = content scrolls down
      ScrollDirection.forward => true,
      ScrollDirection.idle => n.metrics.extentAfter < 1 ? true : _fabVisible, // reached the end: show again
    };
    if (show != _fabVisible) setState(() => _fabVisible = show);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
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
      body: NotificationListener<UserScrollNotification>(onNotification: _onScroll, child: shell),
      floatingActionButton: AnimatedSlide(
        offset: _fabVisible ? Offset.zero : const Offset(0, 2),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _fabVisible ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          child: IgnorePointer(
            ignoring: !_fabVisible,
            child: FloatingActionButton.extended(
              heroTag: 'quick-note',
              onPressed: () => showQuickNoteSheet(context),
              icon: const Icon(Icons.edit_note_rounded),
              label: Text(l.fabNote.replaceFirst('+', '').trim()),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) {
          setState(() => _fabVisible = true); // always available on a fresh tab
          shell.goBranch(i, initialLocation: i == shell.currentIndex);
        },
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
