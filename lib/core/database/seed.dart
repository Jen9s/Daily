import 'package:drift/drift.dart';

import '../utils/date_utils.dart';
import '../utils/ids.dart';
import 'app_database.dart';

/// Sample content shown on first run. Same data as prototype/js/store.js seed().
/// Only runs when the database has no rows at all (soft-deleted rows count).
Future<void> seedIfEmpty(AppDatabase db, {required bool russian}) async {
  final hasEvents = (await (db.select(db.events)..limit(1)).get()).isNotEmpty;
  final hasHabits = (await (db.select(db.habits)..limit(1)).get()).isNotEmpty;
  final hasGoals = (await (db.select(db.goals)..limit(1)).get()).isNotEmpty;
  final hasNotes = (await (db.select(db.notes)..limit(1)).get()).isNotEmpty;
  if (hasEvents || hasHabits || hasGoals || hasNotes) return;

  final s = russian ? _seedRu : _seedEn;
  final today = DateTime.now();
  final now = nowUtc();

  await db.transaction(() async {
    // Weekly class, two weeks ago, 18:30.
    await db.into(db.events).insert(
          EventsCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            title: s['classTitle']!,
            type: 'class',
            date: toDateKey(addDays(today, -14)),
            time: const Value('18:30'),
            repeat: 'weekly',
          ),
        );

    // Yearly birthday, 3 days from now (year 1980 is the anchor).
    final bday = toDateKey(addDays(today, 3));
    await db.into(db.events).insert(
          EventsCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            title: s['birthdayTitle']!,
            type: 'birthday',
            date: '1980${bday.substring(4)}',
            repeat: 'yearly',
          ),
        );

    // Habits.
    final readId = newId();
    await db.into(db.habits).insert(
          HabitsCompanion.insert(
            id: readId,
            createdAt: now,
            updatedAt: now,
            name: s['readHabit']!,
            icon: '📖',
            scheduleType: 'daily',
            weekdays: '',
            sortOrder: 0,
          ),
        );
    final runId = newId();
    await db.into(db.habits).insert(
          HabitsCompanion.insert(
            id: runId,
            createdAt: now,
            updatedAt: now,
            name: s['runHabit']!,
            icon: '🏃',
            scheduleType: 'weekdays',
            weekdays: '1,3,5',
            sortOrder: 1,
          ),
        );

    // Habit logs: reading the last 3 days; running on its scheduled days (Mon/Wed/Fri) over the last 10.
    for (var i = 1; i <= 3; i++) {
      await db.into(db.habitLogs).insert(
            HabitLogsCompanion.insert(
              id: newId(),
              createdAt: now,
              updatedAt: now,
              habitId: readId,
              dateKey: toDateKey(addDays(today, -i)),
            ),
          );
    }
    const runWeekdays = {1, 3, 5};
    for (var i = 1; i <= 10; i++) {
      final past = addDays(today, -i);
      if (runWeekdays.contains(past.weekday)) {
        await db.into(db.habitLogs).insert(
              HabitLogsCompanion.insert(
                id: newId(),
                createdAt: now,
                updatedAt: now,
                habitId: runId,
                dateKey: toDateKey(past),
              ),
            );
      }
    }

    // Big goal with three milestones.
    final bigGoalId = newId();
    await db.into(db.goals).insert(
          GoalsCompanion.insert(
            id: bigGoalId,
            createdAt: now,
            updatedAt: now,
            title: s['bigGoal']!,
            size: 'big',
            deadline: Value(toDateKey(addDays(today, 60))),
            mode: 'milestones',
            manualProgress: 0,
          ),
        );
    final milestones = [
      (title: s['ms1']!, done: true, deadline: null),
      (title: s['ms2']!, done: false, deadline: null),
      (title: s['ms3']!, done: false, deadline: toDateKey(addDays(today, 7))),
    ];
    for (var i = 0; i < milestones.length; i++) {
      final m = milestones[i];
      await db.into(db.milestones).insert(
            MilestonesCompanion.insert(
              id: newId(),
              createdAt: now,
              updatedAt: now,
              goalId: bigGoalId,
              title: m.title,
              done: m.done,
              deadline: Value(m.deadline),
              sortOrder: i,
            ),
          );
    }

    // Small goal linked to the running habit.
    await db.into(db.goals).insert(
          GoalsCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            title: s['smallGoal']!,
            size: 'small',
            mode: 'habit',
            manualProgress: 0,
            habitId: Value(runId),
            target: const Value(20),
          ),
        );

    // One note.
    await db.into(db.notes).insert(
          NotesCompanion.insert(
            id: newId(),
            createdAt: now,
            updatedAt: now,
            body: s['note']!,
          ),
        );
  });
}

const Map<String, String> _seedEn = {
  'classTitle': 'English class',
  'birthdayTitle': 'Mom’s birthday',
  'readHabit': 'Read 20 pages',
  'runHabit': 'Run',
  'bigGoal': 'Learn Spanish',
  'ms1': 'Finish the basics course',
  'ms2': 'Hold a 10-minute chat',
  'ms3': 'Pass the B1 exam',
  'smallGoal': 'Run 20 times',
  'note': 'Ideas for the weekend: visit the old town, try the new bakery.',
};

const Map<String, String> _seedRu = {
  'classTitle': 'Английский язык',
  'birthdayTitle': 'День рождения мамы',
  'readHabit': 'Читать 20 страниц',
  'runHabit': 'Бег',
  'bigGoal': 'Выучить испанский',
  'ms1': 'Пройти базовый курс',
  'ms2': 'Поговорить 10 минут',
  'ms3': 'Сдать экзамен B1',
  'smallGoal': 'Пробежать 20 раз',
  'note': 'Идеи на выходные: прогуляться по старому городу, попробовать новую пекарню.',
};
