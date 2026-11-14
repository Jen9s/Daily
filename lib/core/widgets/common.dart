import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Standard page padding; bottom leaves room for the floating quick-note button.
const pagePadding = EdgeInsets.fromLTRB(16, 8, 16, 112);

/// Soft rounded card with an optional title — the basic building block of every screen.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.trailing, required this.child, this.padding = const EdgeInsets.all(18)});

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: [BoxShadow(color: scheme.shadow, blurRadius: 12, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null || trailing != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  if (title != null) Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium)),
                  ?trailing,
                ],
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Screen header row: big title + optional action (e.g. "+ New habit").
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
          ?action,
        ],
      ),
    );
  }
}

/// Rounded progress bar: 0% is empty from the very start, 100% fills to the very end.
class DailyProgressBar extends StatelessWidget {
  const DailyProgressBar({super.key, required this.percent, this.showLabel = true});

  /// 0..100
  final int percent;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final v = percent.clamp(0, 100);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: v / 100),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              builder: (c, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                color: p.accent,
                backgroundColor: p.track,
              ),
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 42,
            child: Text('$v%', textAlign: TextAlign.right, style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ],
    );
  }
}

/// Muted one-line hint for empty lists.
class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(text, style: TextStyle(color: context.palette.muted)));
}

/// Asks "Delete “name”?" and returns true if confirmed.
Future<bool> confirmDelete(BuildContext context, String name) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(l.confirmDelete(name)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.commonCancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
          onPressed: () => Navigator.pop(c, true),
          child: Text(l.commonDelete),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Asks to discard unsaved changes; true = discard.
Future<bool> confirmDiscard(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(l.confirmDiscard),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.commonCancel)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.commonDelete)),
      ],
    ),
  );
  return ok ?? false;
}

/// Opens a rounded bottom sheet form (used for all add/edit forms).
Future<T?> showFormSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true, // above the shell's note button and tab bar
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: builder(c)),
    ),
  );
}
