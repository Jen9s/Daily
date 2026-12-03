import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/habit.dart';
import '../domain/habit_logic.dart';
import 'habit_form.dart';
import 'habit_icon.dart';

/// Habits tab: one card per habit with streak stats and a 7-day check strip.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final logs = ref.watch(habitLogsProvider).value ?? const <HabitLog>[];
    final todayKey = ref.watch(todayKeyProvider);
    final locale = Localizations.localeOf(context).toString();

    return ListView(
      padding: pagePadding,
      children: [
        PageHeader(
          title: l.navHabits,
          action: FilledButton(onPressed: () => showHabitForm(context), child: Text(l.habitsAdd)),
        ),
        if (habits.isEmpty)
          EmptyHint(l.habitsEmpty)
        else
          for (final habit in habits)
            _HabitCard(habit: habit, logs: logs, todayKey: todayKey, locale: locale),
      ],
    );
  }
}

enum _HabitAction { edit, delete }

class _HabitCard extends ConsumerWidget {
  const _HabitCard({
    required this.habit,
    required this.logs,
    required this.todayKey,
    required this.locale,
  });

  final Habit habit;
  final List<HabitLog> logs;
  final String todayKey;
  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    final streak = currentStreak(habit, logs, todayKey);
    final best = bestStreak(habit, logs);
    final doneKeys = {
      for (final log in logs)
        if (log.habitId == habit.id && log.deletedAt == null) log.dateKey,
    };
    final today = fromDateKey(todayKey) ?? startOfDay(DateTime.now());
    final monday = startOfWeek(today);
    final days = [for (var i = 0; i < 7; i++) addDays(monday, i)];
    final stats = '${l.habitsStreak(l.unitDay(streak))} · ${l.habitsBest(l.unitDay(best))}';

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              HabitIcon(icon: habit.icon, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stats,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.muted, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_HabitAction>(
                icon: Icon(Icons.more_vert_rounded, color: palette.muted),
                onSelected: (action) => _onAction(context, ref, action),
                itemBuilder: (_) => [
                  PopupMenuItem(value: _HabitAction.edit, child: Text(l.commonEdit)),
                  PopupMenuItem(
                    value: _HabitAction.delete,
                    child: Text(l.commonDelete, style: TextStyle(color: scheme.error)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final day in days)
                Expanded(
                  child: _DayCheck(
                    label: DateFormat('E', locale).format(day),
                    semanticsLabel: l.habitsToggleDay(DateFormat('d MMMM', locale).format(day)),
                    done: doneKeys.contains(toDateKey(day)),
                    due: isDue(habit, toDateKey(day)),
                    isToday: toDateKey(day) == todayKey,
                    future: toDateKey(day).compareTo(todayKey) > 0,
                    onTap: () {
                      ref.read(habitsRepositoryProvider).toggleLog(habit.id, toDateKey(day));
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _onAction(BuildContext context, WidgetRef ref, _HabitAction action) async {
    switch (action) {
      case _HabitAction.edit:
        await showHabitForm(context, habit: habit);
      case _HabitAction.delete:
        final ok = await confirmDelete(context, habit.name);
        if (ok) await ref.read(habitsRepositoryProvider).remove(habit.id);
    }
  }
}

/// One day in the 7-day strip: weekday label above a round check circle.
class _DayCheck extends StatelessWidget {
  const _DayCheck({
    required this.label,
    required this.semanticsLabel,
    required this.done,
    required this.due,
    required this.isToday,
    required this.future,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final bool done;

  /// Not-due days are dimmed but still tappable.
  final bool due;
  final bool isToday;

  /// Later than today: shown dimmed and not tappable.
  final bool future;

  /// Null when the day cannot be toggled (future days).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isToday ? palette.accentText : palette.muted,
          ),
        ),
        const SizedBox(height: 4),
        Opacity(
          opacity: future ? 0.35 : (due ? 1 : 0.55),
          child: Semantics(
            button: true,
            enabled: !future,
            checked: done,
            label: semanticsLabel,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: future ? null : onTap,
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: isToday
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.accent.withValues(alpha: 0.55), width: 2),
                      )
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? palette.accent : Colors.transparent,
                    border: Border.all(color: done ? palette.accent : scheme.outline, width: 1.5),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: done
                        ? Icon(Icons.check_rounded, key: const ValueKey('done'), size: 20, color: palette.onAccent)
                        : const SizedBox.shrink(key: ValueKey('open')),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
