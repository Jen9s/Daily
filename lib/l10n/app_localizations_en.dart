// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get goalsComplete => 'Done';

  @override
  String get workStepAway => 'Step away';

  @override
  String get workBack => 'I\'m back';

  @override
  String workAwaySince(String time) {
    return 'Away since $time';
  }

  @override
  String workAwayFor(String duration) {
    return 'Away $duration';
  }

  @override
  String workAwayTotal(String duration) {
    return 'Away in total: $duration';
  }

  @override
  String get workBreaksTitle => 'Breaks';

  @override
  String get workBreaksEmpty => 'No breaks today';

  @override
  String workBreakItem(String from, String to, String duration) {
    return '$from–$to · away $duration';
  }

  @override
  String workBreakOpen(String from) {
    return '$from – …';
  }

  @override
  String durationHM(int h, int m) {
    return '$h h $m min';
  }

  @override
  String durationM(int m) {
    return '$m min';
  }

  @override
  String goalsCheckins(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Marked $n days',
      one: 'Marked $n day',
    );
    return '$_temp0';
  }

  @override
  String get goalsDoneToday => 'Done today';

  @override
  String get workArrive => 'I\'m at work';

  @override
  String workArrivedAt(String time) {
    return 'Arrived $time';
  }

  @override
  String get workEditTime => 'Change time';

  @override
  String get workExact => 'Exactly on time';

  @override
  String get workLeave => 'I\'m leaving';

  @override
  String workLeaveAt(String time) {
    return 'Leave at $time';
  }

  @override
  String workLeftAt(String time) {
    return 'Left at $time';
  }

  @override
  String get workLogAnyway => 'Log anyway';

  @override
  String get workLunchNote => 'Includes a 45-min lunch break';

  @override
  String workOvertime(String duration) {
    return '+$duration overtime';
  }

  @override
  String get workResetConfirm => 'Clear this day\'s work times?';

  @override
  String get workResetDay => 'Reset day';

  @override
  String get workTitle => 'Work day';

  @override
  String workUndertime(String duration) {
    return '$duration short';
  }

  @override
  String get workUndoLeave => 'Undo leave';

  @override
  String get workWeekend => 'Day off 🎉';

  @override
  String workWorked(String duration) {
    return 'Worked $duration';
  }

  @override
  String get commonClear => 'Clear';

  @override
  String get eventTitleRequired => 'Enter a title.';

  @override
  String get notesClear => 'Clear search';

  @override
  String get goalsTargetInvalid => 'Enter a whole number, 1 or more.';

  @override
  String get goalsTitleRequired => 'Enter a title.';

  @override
  String get habitsNameRequired => 'Enter a name.';

  @override
  String get appTitle => 'Daily';

  @override
  String get calAddEvent => '+ Event';

  @override
  String get calNext => 'Next month';

  @override
  String get calNoItems => 'Nothing on this day.';

  @override
  String get calPrev => 'Previous month';

  @override
  String get calToday => 'Today';

  @override
  String get cityDefault => 'Los Angeles';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonNone => 'None';

  @override
  String get commonSave => 'Save';

  @override
  String get commonUntitled => 'Untitled';

  @override
  String confirmDelete(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get confirmDiscard => 'Discard unsaved changes?';

  @override
  String get eventDate => 'Date';

  @override
  String get eventEditTitle => 'Edit event';

  @override
  String get eventNewTitle => 'New event';

  @override
  String get eventNotes => 'Notes';

  @override
  String get eventRepeat => 'Repeat';

  @override
  String get eventTime => 'Time (optional)';

  @override
  String get eventTitle => 'Title';

  @override
  String get eventType => 'Type';

  @override
  String get fabNote => '+ note';

  @override
  String get goalsAdd => '+ New goal';

  @override
  String goalsDeadline(String date) {
    return 'Deadline: $date';
  }

  @override
  String get goalsDeadlineOptional => 'Deadline (optional)';

  @override
  String get goalsEditTitle => 'Edit goal';

  @override
  String get goalsEmpty => 'No goals yet.';

  @override
  String get goalsHabit => 'Habit';

  @override
  String get goalsHabitNone => 'No habit selected';

  @override
  String goalsHabitProgress(String done, String target) {
    return '$done of $target';
  }

  @override
  String get goalsHabitRequired => 'Choose a habit to link.';

  @override
  String get goalsManualValue => 'Progress';

  @override
  String goalsMilestoneCount(String done, String total) {
    return '$done of $total done';
  }

  @override
  String get goalsMilestoneDeadline => 'Deadline (optional)';

  @override
  String get goalsMilestoneTitle => 'New milestone';

  @override
  String get goalsMilestones => 'Milestones';

  @override
  String get goalsMode => 'Progress tracking';

  @override
  String get goalsModeHabit => 'Linked habit';

  @override
  String get goalsModeManual => 'Manual slider';

  @override
  String get goalsModeMilestones => 'Milestones';

  @override
  String get goalsNewTitle => 'New goal';

  @override
  String get goalsNoDeadline => 'No deadline';

  @override
  String get goalsNoMilestones => 'No milestones yet.';

  @override
  String get goalsNoSection => 'Nothing here yet.';

  @override
  String get goalsPickHabit => 'Choose a habit';

  @override
  String get goalsProgress => 'Progress';

  @override
  String get goalsSectionBig => 'Big goals';

  @override
  String get goalsSectionSmall => 'Small goals';

  @override
  String get goalsSize => 'Size';

  @override
  String get goalsSizeBig => 'Big';

  @override
  String get goalsSizeSmall => 'Small';

  @override
  String get goalsTarget => 'Target (check-ins)';

  @override
  String get goalsTitle => 'Title';

  @override
  String get greetAfternoon => 'Good afternoon';

  @override
  String get greetEvening => 'Good evening';

  @override
  String get greetMorning => 'Good morning';

  @override
  String get greetNight => 'Good night';

  @override
  String get habitsAdd => '+ New habit';

  @override
  String habitsBest(String value) {
    return 'Best: $value';
  }

  @override
  String get habitsDaily => 'Every day';

  @override
  String get habitsDays => 'Days of the week';

  @override
  String get habitsEditTitle => 'Edit habit';

  @override
  String get habitsEmpty => 'No habits yet. Add one to start tracking.';

  @override
  String get habitsIcon => 'Icon';

  @override
  String get habitsName => 'Name';

  @override
  String get habitsNewTitle => 'New habit';

  @override
  String get habitsPickDay => 'Pick at least one day.';

  @override
  String get habitsSchedule => 'Schedule';

  @override
  String habitsStreak(String value) {
    return '🔥 $value';
  }

  @override
  String habitsToggleDay(String date) {
    return 'Toggle $date';
  }

  @override
  String get habitsWeekdays => 'Specific days';

  @override
  String get langToggle => 'Switch language';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navGoals => 'Goals';

  @override
  String get navHabits => 'Habits';

  @override
  String get navMain => 'Main navigation';

  @override
  String get navNotes => 'Notes';

  @override
  String get navToday => 'Today';

  @override
  String get notesAdd => '+ New note';

  @override
  String get notesBody => 'Note';

  @override
  String get notesEditTitle => 'Edit note';

  @override
  String get notesEmpty => 'No notes yet.';

  @override
  String get notesLink => 'Link to';

  @override
  String get notesLinkEvent => 'Event';

  @override
  String get notesLinkGoal => 'Goal';

  @override
  String get notesLinkHabit => 'Habit';

  @override
  String get notesLinkItem => 'Item';

  @override
  String get notesLinkedMissing => 'Deleted item';

  @override
  String notesLinkedTo(String name) {
    return 'Linked to: $name';
  }

  @override
  String get notesNewTitle => 'New note';

  @override
  String get notesNoResults => 'No notes match your search.';

  @override
  String get notesSearch => 'Search notes';

  @override
  String get notesTitle => 'Title (optional)';

  @override
  String get notifChannelDeadlines => 'Deadlines';

  @override
  String notifDeadlineBody(String date) {
    return 'Due $date';
  }

  @override
  String notifDeadlineTomorrow(String title) {
    return 'Tomorrow is the deadline: $title';
  }

  @override
  String notifDeadlineWeek(String title) {
    return 'In a week: $title';
  }

  @override
  String get quickDone => 'Done';

  @override
  String get quickIdle => 'Saves as you type';

  @override
  String get quickPlaceholder => 'Type a thought…';

  @override
  String get quickSaved => 'Saved';

  @override
  String get quickSaving => 'Saving…';

  @override
  String get quickTitle => 'Quick note';

  @override
  String get repeatDaily => 'Daily';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get repeatNone => 'Does not repeat';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatYearly => 'Yearly';

  @override
  String get seedBigGoal => 'Learn Spanish';

  @override
  String get seedBirthdayTitle => 'Mom’s birthday';

  @override
  String get seedClassTitle => 'English class';

  @override
  String get seedMs1 => 'Finish the basics course';

  @override
  String get seedMs2 => 'Hold a 10-minute chat';

  @override
  String get seedMs3 => 'Pass the B1 exam';

  @override
  String get seedNote =>
      'Ideas for the weekend: visit the old town, try the new bakery.';

  @override
  String get seedReadHabit => 'Read 20 pages';

  @override
  String get seedRunHabit => 'Run';

  @override
  String get seedSmallGoal => 'Run 20 times';

  @override
  String get todayAgenda => 'Agenda';

  @override
  String get todayAgendaEmpty => 'Nothing planned for today.';

  @override
  String get todayAllDay => 'All day';

  @override
  String get todayGoalDeadline => 'Goal deadline';

  @override
  String get todayGoals => 'Active goals';

  @override
  String get todayGoalsEmpty => 'No active goals yet.';

  @override
  String get todayHabits => 'Habits due today';

  @override
  String get todayHabitsEmpty => 'No habits due today.';

  @override
  String get todayMilestoneDeadline => 'Milestone deadline';

  @override
  String get todayWeather => 'Weather';

  @override
  String get typeBirthday => 'Birthday';

  @override
  String get typeClass => 'Class';

  @override
  String get typeEvent => 'Event';

  @override
  String get typeMeeting => 'Meeting';

  @override
  String get typeReminder => 'Reminder';

  @override
  String unitDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      many: '$n days',
      few: '$n days',
      one: '$n day',
    );
    return '$_temp0';
  }

  @override
  String weatherCity(String city) {
    return 'Weather · $city';
  }

  @override
  String get weatherError => 'Could not load the weather.';

  @override
  String weatherFallback(String city) {
    return 'Location unavailable: showing weather for $city.';
  }

  @override
  String get weatherForecast => '5-day forecast';

  @override
  String get weatherLoading => 'Getting the weather…';

  @override
  String weatherOffline(String time) {
    return 'Offline: showing data from $time.';
  }

  @override
  String get weatherRetry => 'Retry';

  @override
  String weatherWind(String speed) {
    return 'Wind $speed km/h';
  }

  @override
  String get wxClear => 'Clear sky';

  @override
  String get wxDrizzle => 'Drizzle';

  @override
  String get wxFog => 'Fog';

  @override
  String get wxFreezingDrizzle => 'Freezing drizzle';

  @override
  String get wxFreezingRain => 'Freezing rain';

  @override
  String get wxMostlyClear => 'Mainly clear';

  @override
  String get wxOvercast => 'Overcast';

  @override
  String get wxPartlyCloudy => 'Partly cloudy';

  @override
  String get wxRain => 'Rain';

  @override
  String get wxShowers => 'Rain showers';

  @override
  String get wxSnow => 'Snow';

  @override
  String get wxSnowGrains => 'Snow grains';

  @override
  String get wxSnowShowers => 'Snow showers';

  @override
  String get wxThunderHail => 'Thunderstorm with hail';

  @override
  String get wxThunderstorm => 'Thunderstorm';

  @override
  String get wxUnknown => 'No data';
}
