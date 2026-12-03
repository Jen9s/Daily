import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../calendar/domain/event.dart';
import '../../calendar/presentation/agenda.dart';
import '../../goals/domain/goal.dart';
import '../../goals/domain/goal_log.dart';
import '../../goals/domain/goal_logic.dart';
import '../../goals/presentation/check_circle_button.dart';
import '../../goals/presentation/goal_checkins.dart';
import '../../habits/domain/habit.dart';
import '../../habits/domain/habit_logic.dart';
import '../../habits/presentation/habit_icon.dart';
import '../../weather/presentation/weather_card.dart';
import '../../work/presentation/work_card.dart';

// ---------------------------------------------------------------------------
// Pure logic (no widgets).
// ---------------------------------------------------------------------------

enum DayPart { morning, afternoon, evening, night }

/// 5-11 morning, 12-16 afternoon, 17-22 evening, otherwise night.
DayPart dayPartForHour(int hour) {
  if (hour >= 5 && hour < 12) return DayPart.morning;
  if (hour >= 12 && hour < 17) return DayPart.afternoon;
  if (hour >= 17 && hour < 23) return DayPart.evening;
  return DayPart.night;
}

String greetingFor(AppLocalizations l, DayPart part) => switch (part) {
  DayPart.morning => l.greetMorning,
  DayPart.afternoon => l.greetAfternoon,
  DayPart.evening => l.greetEvening,
  DayPart.night => l.greetNight,
};

/// Live habits scheduled on [dateKey].
List<Habit> habitsDueOn(List<Habit> habits, String dateKey) => [
  for (final h in habits)
    if (h.deletedAt == null && isDue(h, dateKey)) h,
];

/// Whether [habitId] has a live log on [dateKey].
bool isHabitDoneOn(String habitId, String dateKey, List<HabitLog> logs) =>
    logs.any(
      (l) => l.deletedAt == null && l.habitId == habitId && l.dateKey == dateKey,
    );

/// Up to [limit] live goals with progress below 100, highest progress first.
List<({Goal goal, int progress})> topActiveGoals(
  List<Goal> goals,
  List<Milestone> milestones,
  List<HabitLog> logs, {
  int limit = 3,
}) {
  final items = <({Goal goal, int progress})>[];
  for (final g in goals) {
    if (g.deletedAt != null) continue;
    final progress = goalProgress(g, milestones, logs);
    if (progress < 100) items.add((goal: g, progress: progress));
  }
  items.sort((a, b) => b.progress.compareTo(a.progress));
  return items.take(limit).toList();
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();

    final todayKey = ref.watch(todayKeyProvider);
    final today = fromDateKey(todayKey) ?? startOfDay(now);

    final events = ref.watch(eventsProvider).value ?? const <Event>[];
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final milestones = ref.watch(milestonesProvider).value ?? const <Milestone>[];
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final logs = ref.watch(habitLogsProvider).value ?? const <HabitLog>[];
    final checkins = ref.watch(goalLogsProvider).value ?? const <GoalLog>[];

    final greeting = greetingFor(l, dayPartForHour(now.hour));
    final dateText = capitalizeFirst(DateFormat('EEEE, d MMMM', locale).format(today));
    final dayText = DateFormat('d MMMM', locale).format(today);

    final agenda = buildAgenda(
      dateKey: todayKey,
      events: events,
      goals: goals,
      milestones: milestones,
    );
    final dueHabits = habitsDueOn(habits, todayKey);
    final topGoals = topActiveGoals(goals, milestones, logs);

    return RefreshIndicator(
      onRefresh: () => refreshWeather(ref),
      child: ListView(
        padding: pagePadding,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 2),
                Text(dateText, style: TextStyle(color: p.muted, fontSize: 15)),
              ],
            ),
          ),
          const WorkCard(),
          const WeatherCard(),
          SectionCard(
            title: l.todayAgenda,
            child: AgendaList(items: agenda, emptyText: l.todayAgendaEmpty),
          ),
          SectionCard(
            title: l.todayHabits,
            child: dueHabits.isEmpty
                ? EmptyHint(l.todayHabitsEmpty)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final habit in dueHabits)
                        _HabitRow(
                          habit: habit,
                          done: isHabitDoneOn(habit.id, todayKey, logs),
                          streak: currentStreak(habit, logs, todayKey),
                          todayKey: todayKey,
                          dateText: dayText,
                        ),
                    ],
                  ),
          ),
          SectionCard(
            title: l.todayGoals,
            child: topGoals.isEmpty
                ? EmptyHint(l.todayGoalsEmpty)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in topGoals)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      item.goal.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 6),
                                    DailyProgressBar(percent: item.progress),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              CheckCircleButton(
                                done: isGoalDoneOn(item.goal.id, todayKey, checkins),
                                tooltip: l.goalsDoneToday,
                                onTap: () => ref
                                    .read(goalsRepositoryProvider)
                                    .toggleGoalLog(item.goal.id, todayKey),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _HabitRow extends ConsumerWidget {
  const _HabitRow({
    required this.habit,
    required this.done,
    required this.streak,
    required this.todayKey,
    required this.dateText,
  });

  final Habit habit;
  final bool done;
  final int streak;
  final String todayKey;

  /// Human-readable today (e.g. "14 ноября"), used in the button tooltip.
  final String dateText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final p = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CheckCircleButton(
            done: done,
            tooltip: l.habitsToggleDay(dateText),
            onTap: () => ref.read(habitsRepositoryProvider).toggleLog(habit.id, todayKey),
          ),
          const SizedBox(width: 12),
          if (habit.icon.isNotEmpty) ...[
            HabitIcon(icon: habit.icon, size: 20),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  l.habitsStreak(l.unitDay(streak)),
                  style: TextStyle(color: p.muted, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
