import 'package:go_router/go_router.dart';

import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/goals/presentation/goals_screen.dart';
import '../../features/habits/presentation/habits_screen.dart';
import '../../features/notes/presentation/notes_screen.dart';
import '../../features/today/presentation/today_screen.dart';
import '../widgets/app_shell.dart';

/// Tab routes, in bottom-nav order.
abstract final class Routes {
  static const today = '/today';
  static const calendar = '/calendar';
  static const habits = '/habits';
  static const goals = '/goals';
  static const notes = '/notes';
}

final appRouter = GoRouter(
  initialLocation: Routes.today,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: Routes.today, builder: (c, s) => const TodayScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: Routes.calendar, builder: (c, s) => const CalendarScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: Routes.habits, builder: (c, s) => const HabitsScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: Routes.goals, builder: (c, s) => const GoalsScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: Routes.notes, builder: (c, s) => const NotesScreen())]),
      ],
    ),
  ],
);
