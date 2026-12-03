import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../features/calendar/data/drift_events_repository.dart';
import '../features/calendar/domain/event.dart';
import '../features/calendar/domain/events_repository.dart';
import '../features/goals/data/drift_goals_repository.dart';
import '../features/goals/domain/goal.dart';
import '../features/goals/domain/goal_log.dart';
import '../features/goals/domain/goals_repository.dart';
import '../features/habits/data/drift_habits_repository.dart';
import '../features/habits/domain/habit.dart';
import '../features/habits/domain/habits_repository.dart';
import '../features/notes/data/drift_notes_repository.dart';
import '../features/notes/domain/note.dart';
import '../features/notes/domain/notes_repository.dart';
import '../features/weather/data/open_meteo_weather_repository.dart';
import '../features/weather/domain/weather_repository.dart';
import '../features/work/data/drift_work_repository.dart';
import '../features/work/domain/work_break.dart';
import '../features/work/domain/work_day.dart';
import '../features/work/domain/work_repository.dart';
import '../l10n/app_localizations.dart';
import 'database/app_database.dart';
import 'locale_controller.dart';
import 'notifications/notification_service.dart';
import 'notifications/reminder_planner.dart';
import 'utils/date_utils.dart';

/// The app database. Closed when the provider container is disposed.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final eventsRepositoryProvider = Provider<EventsRepository>(
  (ref) => DriftEventsRepository(ref.watch(appDatabaseProvider)),
);

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => DriftHabitsRepository(ref.watch(appDatabaseProvider)),
);

final goalsRepositoryProvider = Provider<GoalsRepository>(
  (ref) => DriftGoalsRepository(ref.watch(appDatabaseProvider)),
);

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => DriftNotesRepository(ref.watch(appDatabaseProvider)),
);

final workRepositoryProvider = Provider<WorkRepository>(
  (ref) => DriftWorkRepository(ref.watch(appDatabaseProvider)),
);

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  final repo = OpenMeteoWeatherRepository(ref.watch(appDatabaseProvider));
  ref.onDispose(repo.close);
  return repo;
});

/// Live (non-deleted) events.
final eventsProvider = StreamProvider<List<Event>>(
  (ref) => ref.watch(eventsRepositoryProvider).watchAll(),
);

/// Live (non-deleted) habits, ordered by sortOrder.
final habitsProvider = StreamProvider<List<Habit>>(
  (ref) => ref.watch(habitsRepositoryProvider).watchAll(),
);

/// Live (non-deleted) habit logs for all habits.
final habitLogsProvider = StreamProvider<List<HabitLog>>(
  (ref) => ref.watch(habitsRepositoryProvider).watchLogs(),
);

/// Live (non-deleted) goals.
final goalsProvider = StreamProvider<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).watchAll(),
);

/// Live (non-deleted) milestones of all goals.
final milestonesProvider = StreamProvider<List<Milestone>>(
  (ref) => ref.watch(goalsRepositoryProvider).watchMilestones(),
);

/// Live (non-deleted) goal daily check-ins of all goals.
final goalLogsProvider = StreamProvider<List<GoalLog>>(
  (ref) => ref.watch(goalsRepositoryProvider).watchGoalLogs(),
);

/// Live work-time record for one 'YYYY-MM-DD' day (null when there is none).
final workDayProvider = StreamProvider.family<WorkDay?, String>(
  (ref, dateKey) => ref.watch(workRepositoryProvider).watchDay(dateKey),
);

/// Live work breaks ("stepped away") of one 'YYYY-MM-DD' day, oldest first.
final workBreaksProvider = StreamProvider.family<List<WorkBreak>, String>(
  (ref, dateKey) => ref.watch(workRepositoryProvider).watchBreaks(dateKey),
);

/// Live (non-deleted) notes.
final notesProvider = StreamProvider<List<Note>>(
  (ref) => ref.watch(notesRepositoryProvider).watchAll(),
);

/// The language in use: the user's choice, or the phone's language resolved
/// to a supported locale (English fallback).
final effectiveLocaleProvider = Provider<Locale>((ref) {
  final chosen = ref.watch(localeProvider);
  return chosen ?? resolveLocale(ui.PlatformDispatcher.instance.locale);
});

/// Weather for the Today screen (cached 30 minutes, see WeatherRepository.get).
/// Re-evaluated when the language changes (it selects the fallback city).
final weatherProvider = FutureProvider<WeatherResult>((ref) {
  final locale = ref.watch(effectiveLocaleProvider);
  return ref
      .watch(weatherRepositoryProvider)
      .get(
        fallback: weatherFallbackFor(locale.languageCode),
        languageCode: locale.languageCode,
      );
});

/// Today's local date key ('YYYY-MM-DD'). Computed once per container; invalidate
/// it (ref.invalidate(todayKeyProvider)) on app resume or after midnight.
final todayKeyProvider = Provider<String>((ref) => toDateKey(DateTime.now()));

/// Local notifications (deadline reminders). Call init() or requestPermission()
/// before scheduling; deadlineRemindersProvider does the init itself.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

/// Keeps deadline reminders for goals and milestones in sync with the data.
/// Watch it once from the app root (e.g. in app.dart) to activate it. Changes
/// are debounced by one second.
final deadlineRemindersProvider = Provider<void>((ref) {
  Timer? timer;
  ref.onDispose(() => timer?.cancel());

  void schedule() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 1), () async {
      final goals = ref.read(goalsProvider).value;
      final milestones = ref.read(milestonesProvider).value;
      // Wait until both lists have loaded, so an empty loading state never
      // cancels the existing reminders.
      if (goals == null || milestones == null) return;
      final locale = ref.read(effectiveLocaleProvider);
      final reminders = planDeadlineReminders(
        goals: goals,
        milestones: milestones,
        now: DateTime.now(),
      );
      final service = ref.read(notificationServiceProvider);
      await service.init();
      await service.rescheduleAll(reminders, lookupAppLocalizations(locale));
    });
  }

  ref.listen(goalsProvider, (_, _) => schedule(), fireImmediately: true);
  ref.listen(milestonesProvider, (_, _) => schedule(), fireImmediately: true);
  ref.listen(effectiveLocaleProvider, (_, _) => schedule());
});
