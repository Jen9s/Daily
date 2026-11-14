import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/calendar/data/drift_events_repository.dart';
import '../features/calendar/domain/event.dart';
import '../features/calendar/domain/events_repository.dart';
import '../features/goals/data/drift_goals_repository.dart';
import '../features/goals/domain/goal.dart';
import '../features/goals/domain/goals_repository.dart';
import '../features/habits/data/drift_habits_repository.dart';
import '../features/habits/domain/habit.dart';
import '../features/habits/domain/habits_repository.dart';
import '../features/notes/data/drift_notes_repository.dart';
import '../features/notes/domain/note.dart';
import '../features/notes/domain/notes_repository.dart';
import '../features/weather/data/open_meteo_weather_repository.dart';
import '../features/weather/domain/weather_repository.dart';
import 'database/app_database.dart';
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

/// Live (non-deleted) notes.
final notesProvider = StreamProvider<List<Note>>(
  (ref) => ref.watch(notesRepositoryProvider).watchAll(),
);

/// Weather for the Today screen (cached 30 minutes, see WeatherRepository.get).
final weatherProvider = FutureProvider<WeatherResult>(
  (ref) => ref.watch(weatherRepositoryProvider).get(),
);

/// Today's local date key ('YYYY-MM-DD'). Computed once per container; invalidate
/// it (ref.invalidate(todayKeyProvider)) on app resume or after midnight.
final todayKeyProvider = Provider<String>((ref) => toDateKey(DateTime.now()));
