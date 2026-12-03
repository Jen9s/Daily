import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../goals/domain/goal.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habit_icon.dart';

/// An unfinished goal on the Today screen with controls to move it forward.
/// No editing or deleting here — that stays on the Goals tab.
///
/// - manual: a slider (saved when released) + "Done" (sets 100%)
/// - milestones: checkboxes for the remaining milestones + "Done" (ticks them all)
/// - habit: progress from the linked habit's check-ins (read-only here)
class TodayGoalTile extends ConsumerStatefulWidget {
  const TodayGoalTile({
    super.key,
    required this.goal,
    required this.progress,
    required this.milestones,
    required this.habits,
    required this.logs,
  });

  final Goal goal;
  final int progress;

  /// Milestones of this goal only.
  final List<Milestone> milestones;
  final List<Habit> habits;
  final List<HabitLog> logs;

  @override
  ConsumerState<TodayGoalTile> createState() => _TodayGoalTileState();
}

class _TodayGoalTileState extends ConsumerState<TodayGoalTile> {
  /// Slider value while dragging; null = show the saved value.
  double? _dragValue;

  Goal get goal => widget.goal;

  Future<void> _saveManual(int value) async {
    await ref.read(goalsRepositoryProvider).update(goal.copyWith(manualProgress: value.clamp(0, 100)));
    if (mounted) setState(() => _dragValue = null);
  }

  Future<void> _completeMilestones(List<Milestone> open) async {
    final repo = ref.read(goalsRepositoryProvider);
    for (final m in open) {
      await repo.updateMilestone(m.copyWith(done: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    final title = Text(
      goal.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: textTheme.titleSmall,
    );

    final Widget body;
    Widget? completeButton;

    switch (goal.mode) {
      case GoalMode.manual:
        final value = _dragValue ?? goal.manualProgress.clamp(0, 100).toDouble();
        body = Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                min: 0,
                max: 100,
                divisions: 20,
                label: '${value.round()}%',
                onChanged: (v) => setState(() => _dragValue = v),
                onChangeEnd: (v) => _saveManual(v.round()),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text(
                '${value.round()}%',
                textAlign: TextAlign.right,
                style: TextStyle(color: palette.muted, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],
        );
        completeButton = FilledButton.tonalIcon(
          onPressed: () => _saveManual(100),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(l.goalsComplete),
        );

      case GoalMode.milestones:
        final open = widget.milestones.where((m) => !m.done && m.deletedAt == null).toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            DailyProgressBar(percent: widget.progress),
            if (open.isEmpty)
              EmptyHint(l.goalsNoMilestones)
            else
              for (final m in open)
                CheckboxListTile(
                  value: false,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  visualDensity: VisualDensity.compact,
                  title: Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  onChanged: (_) => ref.read(goalsRepositoryProvider).updateMilestone(m.copyWith(done: true)),
                ),
          ],
        );
        if (open.isNotEmpty) {
          completeButton = FilledButton.tonalIcon(
            onPressed: () => _completeMilestones(open),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: Text(l.goalsComplete),
          );
        }

      case GoalMode.habit:
        final habit = widget.habits.where((h) => h.id == goal.habitId).firstOrNull;
        final done = widget.logs
            .where((x) => x.deletedAt == null && x.habitId == goal.habitId)
            .map((x) => x.dateKey)
            .toSet()
            .length;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            DailyProgressBar(percent: widget.progress),
            if (habit != null && goal.target != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  HabitIcon(icon: habit.icon, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${habit.name} · ${l.goalsHabitProgress('$done', '${goal.target}')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.muted, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: title),
              if (completeButton != null) ...[const SizedBox(width: 8), completeButton],
            ],
          ),
          body,
        ],
      ),
    );
  }
}
