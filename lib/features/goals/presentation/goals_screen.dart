import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habit_icon.dart';
import '../domain/goal.dart';
import '../domain/goal_log.dart';
import '../domain/goal_logic.dart';
import 'check_circle_button.dart';
import 'goal_checkins.dart';
import 'goal_form.dart';

/// Goals tab: big and small goal sections, each goal with progress and milestones.
class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

enum _GoalAction { edit, delete }

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  /// Half-typed milestone titles per goal id. Kept here so they survive rebuilds.
  final Map<String, TextEditingController> _milestoneTitles = {};

  /// Draft milestone deadlines per goal id ('YYYY-MM-DD').
  final Map<String, String?> _milestoneDeadlines = {};

  @override
  void dispose() {
    for (final c in _milestoneTitles.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _titleFor(String goalId) =>
      _milestoneTitles.putIfAbsent(goalId, () => TextEditingController());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final milestones = ref.watch(milestonesProvider).value ?? const <Milestone>[];
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final logs = ref.watch(habitLogsProvider).value ?? const <HabitLog>[];
    final checkins = ref.watch(goalLogsProvider).value ?? const <GoalLog>[];
    final todayKey = ref.watch(todayKeyProvider);
    final locale = Localizations.localeOf(context).toString();

    // Forget drafts of goals that were deleted.
    final liveIds = goals.map((g) => g.id).toSet();
    _milestoneTitles.removeWhere((id, c) {
      if (liveIds.contains(id)) return false;
      c.dispose();
      return true;
    });
    _milestoneDeadlines.removeWhere((id, _) => !liveIds.contains(id));

    List<Widget> section(String title, GoalSize size) {
      final list = goals.where((g) => g.size == size).toList();
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (list.isEmpty)
          EmptyHint(l.goalsNoSection)
        else
          for (final goal in list)
            _goalCard(goal, milestones, habits, logs, checkins, todayKey, locale),
      ];
    }

    return ListView(
      padding: pagePadding,
      children: [
        PageHeader(
          title: l.navGoals,
          action: FilledButton(onPressed: () => showGoalForm(context), child: Text(l.goalsAdd)),
        ),
        if (goals.isEmpty)
          EmptyHint(l.goalsEmpty)
        else ...[
          ...section(l.goalsSectionBig, GoalSize.big),
          ...section(l.goalsSectionSmall, GoalSize.small),
        ],
      ],
    );
  }

  Widget _goalCard(
    Goal goal,
    List<Milestone> allMilestones,
    List<Habit> habits,
    List<HabitLog> logs,
    List<GoalLog> checkins,
    String todayKey,
    String locale,
  ) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final doneToday = isGoalDoneOn(goal.id, todayKey, checkins);
    final checkinCount = goalCheckinDays(goal.id, checkins);

    final ms = allMilestones.where((m) => m.goalId == goal.id).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final progress = goalProgress(goal, allMilestones, logs);
    final showMilestones = goal.mode == GoalMode.milestones || ms.isNotEmpty;

    final modeLabel = switch (goal.mode) {
      GoalMode.manual => l.goalsModeManual,
      GoalMode.milestones => l.goalsModeMilestones,
      GoalMode.habit => l.goalsModeHabit,
    };
    final deadlineText = goal.deadline == null
        ? l.goalsNoDeadline
        : l.goalsDeadline(_formatDate(goal.deadline!, locale));

    String? habitLine;
    Habit? linkedHabit;
    if (goal.mode == GoalMode.habit) {
      Habit? habit;
      for (final h in habits) {
        if (h.id == goal.habitId) habit = h;
      }
      if (habit == null) {
        habitLine = l.goalsHabitNone;
      } else {
        final doneDays = {
          for (final log in logs)
            if (log.habitId == habit.id && log.deletedAt == null) log.dateKey,
        }.length;
        linkedHabit = habit;
        habitLine = '${habit.name} · '
            '${l.goalsHabitProgress('$doneDays', '${goal.target ?? 0}')}';
      }
    }

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 6, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
              ),
              PopupMenuButton<_GoalAction>(
                icon: Icon(Icons.more_vert_rounded, color: palette.muted),
                onSelected: (action) => _onGoalAction(goal, action),
                itemBuilder: (_) => [
                  PopupMenuItem(value: _GoalAction.edit, child: Text(l.commonEdit)),
                  PopupMenuItem(
                    value: _GoalAction.delete,
                    child: Text(l.commonDelete, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                ],
              ),
            ],
          ),
          Text(
            '$deadlineText · $modeLabel',
            style: TextStyle(color: palette.muted, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          DailyProgressBar(percent: progress),
          if (habitLine != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (linkedHabit != null) ...[
                  HabitIcon(icon: linkedHabit.icon, size: 18),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    habitLine,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.muted, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              CheckCircleButton(
                done: doneToday,
                tooltip: l.goalsDoneToday,
                onTap: () => ref.read(goalsRepositoryProvider).toggleGoalLog(goal.id, todayKey),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.goalsDoneToday, style: textTheme.titleSmall),
                    Text(
                      l.goalsCheckins(checkinCount),
                      style: TextStyle(color: palette.muted, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showMilestones) ...[
            const Divider(height: 26),
            _milestonesBlock(goal, ms),
          ],
        ],
      ),
    );
  }

  Widget _milestonesBlock(Goal goal, List<Milestone> ms) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toString();
    final doneCount = ms.where((m) => m.done).length;
    final controller = _titleFor(goal.id);
    final draftDeadline = _milestoneDeadlines[goal.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l.goalsMilestones, style: Theme.of(context).textTheme.titleSmall)),
            Text(
              l.goalsMilestoneCount('$doneCount', '${ms.length}'),
              style: TextStyle(color: palette.muted, fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (ms.isEmpty)
          EmptyHint(l.goalsNoMilestones)
        else
          for (final m in ms) _milestoneRow(m, locale),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addMilestone(goal.id),
                decoration: InputDecoration(hintText: l.goalsMilestoneTitle),
              ),
            ),
            IconButton(
              tooltip: l.goalsMilestoneDeadline,
              icon: Icon(Icons.event_rounded, color: draftDeadline != null ? palette.accent : palette.muted),
              onPressed: () => _pickMilestoneDeadline(goal.id),
            ),
            IconButton.filledTonal(
              tooltip: l.commonAdd,
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _addMilestone(goal.id),
            ),
          ],
        ),
        if (draftDeadline != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InputChip(
                label: Text(l.goalsDeadline(_formatDate(draftDeadline, locale))),
                onDeleted: () => setState(() => _milestoneDeadlines.remove(goal.id)),
              ),
            ),
          ),
      ],
    );
  }

  Widget _milestoneRow(Milestone m, String locale) {
    final l = AppLocalizations.of(context);
    final palette = context.palette;
    return Row(
      children: [
        Checkbox(
          value: m.done,
          onChanged: (v) {
            ref.read(goalsRepositoryProvider).updateMilestone(m.copyWith(done: v ?? false));
          },
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  decoration: m.done ? TextDecoration.lineThrough : null,
                  color: m.done ? palette.muted : null,
                ),
              ),
              if (m.deadline != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      l.goalsDeadline(_formatDate(m.deadline!, locale)),
                      style: TextStyle(color: palette.accentText, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: l.commonDelete,
          icon: Icon(Icons.delete_outline_rounded, color: palette.muted),
          onPressed: () => _removeMilestone(m),
        ),
      ],
    );
  }

  Future<void> _onGoalAction(Goal goal, _GoalAction action) async {
    switch (action) {
      case _GoalAction.edit:
        await showGoalForm(context, goal: goal);
      case _GoalAction.delete:
        final ok = await confirmDelete(context, goal.title);
        if (ok) await ref.read(goalsRepositoryProvider).remove(goal.id);
    }
  }

  Future<void> _pickMilestoneDeadline(String goalId) async {
    final current = _milestoneDeadlines[goalId];
    final currentDate = current == null ? null : fromDateKey(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _milestoneDeadlines[goalId] = toDateKey(picked));
  }

  Future<void> _addMilestone(String goalId) async {
    final controller = _titleFor(goalId);
    final title = controller.text.trim();
    if (title.isEmpty) return;
    final deadline = _milestoneDeadlines[goalId];
    controller.clear();
    setState(() => _milestoneDeadlines.remove(goalId));
    // Deadline reminders need the notification permission; asked at point of use,
    // without blocking the save.
    if (deadline != null) {
      unawaited(ref.read(notificationServiceProvider).requestPermission());
    }
    await ref.read(goalsRepositoryProvider).addMilestone(
          goalId: goalId,
          title: title,
          deadline: deadline,
        );
  }

  Future<void> _removeMilestone(Milestone m) async {
    final ok = await confirmDelete(context, m.title);
    if (!ok) return;
    await ref.read(goalsRepositoryProvider).removeMilestone(m.id);
  }
}

/// Formats a 'YYYY-MM-DD' key as a short localized date, e.g. "14 Nov 2026".
String _formatDate(String key, String locale) {
  final d = fromDateKey(key);
  return d == null ? key : DateFormat('d MMM y', locale).format(d);
}
