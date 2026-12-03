import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @goalsComplete.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get goalsComplete;

  /// No description provided for @workStepAway.
  ///
  /// In en, this message translates to:
  /// **'Step away'**
  String get workStepAway;

  /// No description provided for @workBack.
  ///
  /// In en, this message translates to:
  /// **'I\'m back'**
  String get workBack;

  /// No description provided for @workAwaySince.
  ///
  /// In en, this message translates to:
  /// **'Away since {time}'**
  String workAwaySince(String time);

  /// No description provided for @workAwayFor.
  ///
  /// In en, this message translates to:
  /// **'Away {duration}'**
  String workAwayFor(String duration);

  /// No description provided for @workAwayTotal.
  ///
  /// In en, this message translates to:
  /// **'Away in total: {duration}'**
  String workAwayTotal(String duration);

  /// No description provided for @workBreaksTitle.
  ///
  /// In en, this message translates to:
  /// **'Breaks'**
  String get workBreaksTitle;

  /// No description provided for @workBreaksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No breaks today'**
  String get workBreaksEmpty;

  /// No description provided for @workBreakItem.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to} · away {duration}'**
  String workBreakItem(String from, String to, String duration);

  /// No description provided for @workBreakOpen.
  ///
  /// In en, this message translates to:
  /// **'{from} – …'**
  String workBreakOpen(String from);

  /// No description provided for @durationHM.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String durationHM(int h, int m);

  /// No description provided for @durationM.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String durationM(int m);

  /// No description provided for @goalsCheckins.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Marked {n} day} other{Marked {n} days}}'**
  String goalsCheckins(int n);

  /// No description provided for @goalsDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get goalsDoneToday;

  /// No description provided for @workArrive.
  ///
  /// In en, this message translates to:
  /// **'I\'m at work'**
  String get workArrive;

  /// No description provided for @workArrivedAt.
  ///
  /// In en, this message translates to:
  /// **'Arrived {time}'**
  String workArrivedAt(String time);

  /// No description provided for @workEditTime.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get workEditTime;

  /// No description provided for @workExact.
  ///
  /// In en, this message translates to:
  /// **'Exactly on time'**
  String get workExact;

  /// No description provided for @workLeave.
  ///
  /// In en, this message translates to:
  /// **'I\'m leaving'**
  String get workLeave;

  /// No description provided for @workLeaveAt.
  ///
  /// In en, this message translates to:
  /// **'Leave at {time}'**
  String workLeaveAt(String time);

  /// No description provided for @workLeftAt.
  ///
  /// In en, this message translates to:
  /// **'Left at {time}'**
  String workLeftAt(String time);

  /// No description provided for @workLogAnyway.
  ///
  /// In en, this message translates to:
  /// **'Log anyway'**
  String get workLogAnyway;

  /// No description provided for @workLunchNote.
  ///
  /// In en, this message translates to:
  /// **'Includes a 45-min lunch break'**
  String get workLunchNote;

  /// No description provided for @workOvertime.
  ///
  /// In en, this message translates to:
  /// **'+{duration} overtime'**
  String workOvertime(String duration);

  /// No description provided for @workResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear this day\'s work times?'**
  String get workResetConfirm;

  /// No description provided for @workResetDay.
  ///
  /// In en, this message translates to:
  /// **'Reset day'**
  String get workResetDay;

  /// No description provided for @workTitle.
  ///
  /// In en, this message translates to:
  /// **'Work day'**
  String get workTitle;

  /// No description provided for @workUndertime.
  ///
  /// In en, this message translates to:
  /// **'{duration} short'**
  String workUndertime(String duration);

  /// No description provided for @workUndoLeave.
  ///
  /// In en, this message translates to:
  /// **'Undo leave'**
  String get workUndoLeave;

  /// No description provided for @workWeekend.
  ///
  /// In en, this message translates to:
  /// **'Day off 🎉'**
  String get workWeekend;

  /// No description provided for @workWorked.
  ///
  /// In en, this message translates to:
  /// **'Worked {duration}'**
  String workWorked(String duration);

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @eventTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get eventTitleRequired;

  /// No description provided for @notesClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get notesClear;

  /// No description provided for @goalsTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 1 or more.'**
  String get goalsTargetInvalid;

  /// No description provided for @goalsTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get goalsTitleRequired;

  /// No description provided for @habitsNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get habitsNameRequired;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get appTitle;

  /// No description provided for @calAddEvent.
  ///
  /// In en, this message translates to:
  /// **'+ Event'**
  String get calAddEvent;

  /// No description provided for @calNext.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calNext;

  /// No description provided for @calNoItems.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this day.'**
  String get calNoItems;

  /// No description provided for @calPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calPrev;

  /// No description provided for @calToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calToday;

  /// No description provided for @cityDefault.
  ///
  /// In en, this message translates to:
  /// **'Los Angeles'**
  String get cityDefault;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get commonNone;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get commonUntitled;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String confirmDelete(String name);

  /// No description provided for @confirmDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get confirmDiscard;

  /// No description provided for @eventDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get eventDate;

  /// No description provided for @eventEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get eventEditTitle;

  /// No description provided for @eventNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get eventNewTitle;

  /// No description provided for @eventNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get eventNotes;

  /// No description provided for @eventRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get eventRepeat;

  /// No description provided for @eventTime.
  ///
  /// In en, this message translates to:
  /// **'Time (optional)'**
  String get eventTime;

  /// No description provided for @eventTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get eventTitle;

  /// No description provided for @eventType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get eventType;

  /// No description provided for @fabNote.
  ///
  /// In en, this message translates to:
  /// **'+ note'**
  String get fabNote;

  /// No description provided for @goalsAdd.
  ///
  /// In en, this message translates to:
  /// **'+ New goal'**
  String get goalsAdd;

  /// No description provided for @goalsDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline: {date}'**
  String goalsDeadline(String date);

  /// No description provided for @goalsDeadlineOptional.
  ///
  /// In en, this message translates to:
  /// **'Deadline (optional)'**
  String get goalsDeadlineOptional;

  /// No description provided for @goalsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get goalsEditTitle;

  /// No description provided for @goalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No goals yet.'**
  String get goalsEmpty;

  /// No description provided for @goalsHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get goalsHabit;

  /// No description provided for @goalsHabitNone.
  ///
  /// In en, this message translates to:
  /// **'No habit selected'**
  String get goalsHabitNone;

  /// No description provided for @goalsHabitProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {target}'**
  String goalsHabitProgress(String done, String target);

  /// No description provided for @goalsHabitRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a habit to link.'**
  String get goalsHabitRequired;

  /// No description provided for @goalsManualValue.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get goalsManualValue;

  /// No description provided for @goalsMilestoneCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String goalsMilestoneCount(String done, String total);

  /// No description provided for @goalsMilestoneDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline (optional)'**
  String get goalsMilestoneDeadline;

  /// No description provided for @goalsMilestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'New milestone'**
  String get goalsMilestoneTitle;

  /// No description provided for @goalsMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get goalsMilestones;

  /// No description provided for @goalsMode.
  ///
  /// In en, this message translates to:
  /// **'Progress tracking'**
  String get goalsMode;

  /// No description provided for @goalsModeHabit.
  ///
  /// In en, this message translates to:
  /// **'Linked habit'**
  String get goalsModeHabit;

  /// No description provided for @goalsModeManual.
  ///
  /// In en, this message translates to:
  /// **'Manual slider'**
  String get goalsModeManual;

  /// No description provided for @goalsModeMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get goalsModeMilestones;

  /// No description provided for @goalsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get goalsNewTitle;

  /// No description provided for @goalsNoDeadline.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get goalsNoDeadline;

  /// No description provided for @goalsNoMilestones.
  ///
  /// In en, this message translates to:
  /// **'No milestones yet.'**
  String get goalsNoMilestones;

  /// No description provided for @goalsNoSection.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get goalsNoSection;

  /// No description provided for @goalsPickHabit.
  ///
  /// In en, this message translates to:
  /// **'Choose a habit'**
  String get goalsPickHabit;

  /// No description provided for @goalsProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get goalsProgress;

  /// No description provided for @goalsSectionBig.
  ///
  /// In en, this message translates to:
  /// **'Big goals'**
  String get goalsSectionBig;

  /// No description provided for @goalsSectionSmall.
  ///
  /// In en, this message translates to:
  /// **'Small goals'**
  String get goalsSectionSmall;

  /// No description provided for @goalsSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get goalsSize;

  /// No description provided for @goalsSizeBig.
  ///
  /// In en, this message translates to:
  /// **'Big'**
  String get goalsSizeBig;

  /// No description provided for @goalsSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get goalsSizeSmall;

  /// No description provided for @goalsTarget.
  ///
  /// In en, this message translates to:
  /// **'Target (check-ins)'**
  String get goalsTarget;

  /// No description provided for @goalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get goalsTitle;

  /// No description provided for @greetAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetAfternoon;

  /// No description provided for @greetEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetEvening;

  /// No description provided for @greetMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetMorning;

  /// No description provided for @greetNight.
  ///
  /// In en, this message translates to:
  /// **'Good night'**
  String get greetNight;

  /// No description provided for @habitsAdd.
  ///
  /// In en, this message translates to:
  /// **'+ New habit'**
  String get habitsAdd;

  /// No description provided for @habitsBest.
  ///
  /// In en, this message translates to:
  /// **'Best: {value}'**
  String habitsBest(String value);

  /// No description provided for @habitsDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get habitsDaily;

  /// No description provided for @habitsDays.
  ///
  /// In en, this message translates to:
  /// **'Days of the week'**
  String get habitsDays;

  /// No description provided for @habitsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit habit'**
  String get habitsEditTitle;

  /// No description provided for @habitsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits yet. Add one to start tracking.'**
  String get habitsEmpty;

  /// No description provided for @habitsIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get habitsIcon;

  /// No description provided for @habitsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get habitsName;

  /// No description provided for @habitsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get habitsNewTitle;

  /// No description provided for @habitsPickDay.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one day.'**
  String get habitsPickDay;

  /// No description provided for @habitsSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get habitsSchedule;

  /// No description provided for @habitsStreak.
  ///
  /// In en, this message translates to:
  /// **'🔥 {value}'**
  String habitsStreak(String value);

  /// No description provided for @habitsToggleDay.
  ///
  /// In en, this message translates to:
  /// **'Toggle {date}'**
  String habitsToggleDay(String date);

  /// No description provided for @habitsWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Specific days'**
  String get habitsWeekdays;

  /// No description provided for @langToggle.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get langToggle;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get navGoals;

  /// No description provided for @navHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get navHabits;

  /// No description provided for @navMain.
  ///
  /// In en, this message translates to:
  /// **'Main navigation'**
  String get navMain;

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @notesAdd.
  ///
  /// In en, this message translates to:
  /// **'+ New note'**
  String get notesAdd;

  /// No description provided for @notesBody.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get notesBody;

  /// No description provided for @notesEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get notesEditTitle;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet.'**
  String get notesEmpty;

  /// No description provided for @notesLink.
  ///
  /// In en, this message translates to:
  /// **'Link to'**
  String get notesLink;

  /// No description provided for @notesLinkEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get notesLinkEvent;

  /// No description provided for @notesLinkGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get notesLinkGoal;

  /// No description provided for @notesLinkHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get notesLinkHabit;

  /// No description provided for @notesLinkItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get notesLinkItem;

  /// No description provided for @notesLinkedMissing.
  ///
  /// In en, this message translates to:
  /// **'Deleted item'**
  String get notesLinkedMissing;

  /// No description provided for @notesLinkedTo.
  ///
  /// In en, this message translates to:
  /// **'Linked to: {name}'**
  String notesLinkedTo(String name);

  /// No description provided for @notesNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get notesNewTitle;

  /// No description provided for @notesNoResults.
  ///
  /// In en, this message translates to:
  /// **'No notes match your search.'**
  String get notesNoResults;

  /// No description provided for @notesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get notesSearch;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get notesTitle;

  /// No description provided for @notifChannelDeadlines.
  ///
  /// In en, this message translates to:
  /// **'Deadlines'**
  String get notifChannelDeadlines;

  /// No description provided for @notifDeadlineBody.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String notifDeadlineBody(String date);

  /// No description provided for @notifDeadlineTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is the deadline: {title}'**
  String notifDeadlineTomorrow(String title);

  /// No description provided for @notifDeadlineWeek.
  ///
  /// In en, this message translates to:
  /// **'In a week: {title}'**
  String notifDeadlineWeek(String title);

  /// No description provided for @quickDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get quickDone;

  /// No description provided for @quickIdle.
  ///
  /// In en, this message translates to:
  /// **'Saves as you type'**
  String get quickIdle;

  /// No description provided for @quickPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Type a thought…'**
  String get quickPlaceholder;

  /// No description provided for @quickSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get quickSaved;

  /// No description provided for @quickSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get quickSaving;

  /// No description provided for @quickTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick note'**
  String get quickTitle;

  /// No description provided for @repeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get repeatDaily;

  /// No description provided for @repeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get repeatMonthly;

  /// No description provided for @repeatNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get repeatNone;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get repeatWeekly;

  /// No description provided for @repeatYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get repeatYearly;

  /// No description provided for @seedBigGoal.
  ///
  /// In en, this message translates to:
  /// **'Learn Spanish'**
  String get seedBigGoal;

  /// No description provided for @seedBirthdayTitle.
  ///
  /// In en, this message translates to:
  /// **'Mom’s birthday'**
  String get seedBirthdayTitle;

  /// No description provided for @seedClassTitle.
  ///
  /// In en, this message translates to:
  /// **'English class'**
  String get seedClassTitle;

  /// No description provided for @seedMs1.
  ///
  /// In en, this message translates to:
  /// **'Finish the basics course'**
  String get seedMs1;

  /// No description provided for @seedMs2.
  ///
  /// In en, this message translates to:
  /// **'Hold a 10-minute chat'**
  String get seedMs2;

  /// No description provided for @seedMs3.
  ///
  /// In en, this message translates to:
  /// **'Pass the B1 exam'**
  String get seedMs3;

  /// No description provided for @seedNote.
  ///
  /// In en, this message translates to:
  /// **'Ideas for the weekend: visit the old town, try the new bakery.'**
  String get seedNote;

  /// No description provided for @seedReadHabit.
  ///
  /// In en, this message translates to:
  /// **'Read 20 pages'**
  String get seedReadHabit;

  /// No description provided for @seedRunHabit.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get seedRunHabit;

  /// No description provided for @seedSmallGoal.
  ///
  /// In en, this message translates to:
  /// **'Run 20 times'**
  String get seedSmallGoal;

  /// No description provided for @todayAgenda.
  ///
  /// In en, this message translates to:
  /// **'Agenda'**
  String get todayAgenda;

  /// No description provided for @todayAgendaEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for today.'**
  String get todayAgendaEmpty;

  /// No description provided for @todayAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get todayAllDay;

  /// No description provided for @todayGoalDeadline.
  ///
  /// In en, this message translates to:
  /// **'Goal deadline'**
  String get todayGoalDeadline;

  /// No description provided for @todayGoals.
  ///
  /// In en, this message translates to:
  /// **'Active goals'**
  String get todayGoals;

  /// No description provided for @todayGoalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active goals yet.'**
  String get todayGoalsEmpty;

  /// No description provided for @todayHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits due today'**
  String get todayHabits;

  /// No description provided for @todayHabitsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits due today.'**
  String get todayHabitsEmpty;

  /// No description provided for @todayMilestoneDeadline.
  ///
  /// In en, this message translates to:
  /// **'Milestone deadline'**
  String get todayMilestoneDeadline;

  /// No description provided for @todayWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get todayWeather;

  /// No description provided for @typeBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get typeBirthday;

  /// No description provided for @typeClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get typeClass;

  /// No description provided for @typeEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get typeEvent;

  /// No description provided for @typeMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get typeMeeting;

  /// No description provided for @typeReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get typeReminder;

  /// No description provided for @unitDay.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{{n} day} few{{n} days} many{{n} days} other{{n} days}}'**
  String unitDay(int n);

  /// No description provided for @weatherCity.
  ///
  /// In en, this message translates to:
  /// **'Weather · {city}'**
  String weatherCity(String city);

  /// No description provided for @weatherError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the weather.'**
  String get weatherError;

  /// No description provided for @weatherFallback.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable: showing weather for {city}.'**
  String weatherFallback(String city);

  /// No description provided for @weatherForecast.
  ///
  /// In en, this message translates to:
  /// **'5-day forecast'**
  String get weatherForecast;

  /// No description provided for @weatherLoading.
  ///
  /// In en, this message translates to:
  /// **'Getting the weather…'**
  String get weatherLoading;

  /// No description provided for @weatherOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline: showing data from {time}.'**
  String weatherOffline(String time);

  /// No description provided for @weatherRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get weatherRetry;

  /// No description provided for @weatherWind.
  ///
  /// In en, this message translates to:
  /// **'Wind {speed} km/h'**
  String weatherWind(String speed);

  /// No description provided for @wxClear.
  ///
  /// In en, this message translates to:
  /// **'Clear sky'**
  String get wxClear;

  /// No description provided for @wxDrizzle.
  ///
  /// In en, this message translates to:
  /// **'Drizzle'**
  String get wxDrizzle;

  /// No description provided for @wxFog.
  ///
  /// In en, this message translates to:
  /// **'Fog'**
  String get wxFog;

  /// No description provided for @wxFreezingDrizzle.
  ///
  /// In en, this message translates to:
  /// **'Freezing drizzle'**
  String get wxFreezingDrizzle;

  /// No description provided for @wxFreezingRain.
  ///
  /// In en, this message translates to:
  /// **'Freezing rain'**
  String get wxFreezingRain;

  /// No description provided for @wxMostlyClear.
  ///
  /// In en, this message translates to:
  /// **'Mainly clear'**
  String get wxMostlyClear;

  /// No description provided for @wxOvercast.
  ///
  /// In en, this message translates to:
  /// **'Overcast'**
  String get wxOvercast;

  /// No description provided for @wxPartlyCloudy.
  ///
  /// In en, this message translates to:
  /// **'Partly cloudy'**
  String get wxPartlyCloudy;

  /// No description provided for @wxRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get wxRain;

  /// No description provided for @wxShowers.
  ///
  /// In en, this message translates to:
  /// **'Rain showers'**
  String get wxShowers;

  /// No description provided for @wxSnow.
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get wxSnow;

  /// No description provided for @wxSnowGrains.
  ///
  /// In en, this message translates to:
  /// **'Snow grains'**
  String get wxSnowGrains;

  /// No description provided for @wxSnowShowers.
  ///
  /// In en, this message translates to:
  /// **'Snow showers'**
  String get wxSnowShowers;

  /// No description provided for @wxThunderHail.
  ///
  /// In en, this message translates to:
  /// **'Thunderstorm with hail'**
  String get wxThunderHail;

  /// No description provided for @wxThunderstorm.
  ///
  /// In en, this message translates to:
  /// **'Thunderstorm'**
  String get wxThunderstorm;

  /// No description provided for @wxUnknown.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get wxUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
