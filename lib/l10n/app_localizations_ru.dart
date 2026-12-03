// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get goalsComplete => 'Выполнено';

  @override
  String get workStepAway => 'Отошёл';

  @override
  String get workBack => 'Вернулся';

  @override
  String workAwaySince(String time) {
    return 'Отошёл в $time';
  }

  @override
  String workAwayFor(String duration) {
    return 'Нет на месте $duration';
  }

  @override
  String workAwayTotal(String duration) {
    return 'Отходил всего: $duration';
  }

  @override
  String get workBreaksTitle => 'Перерывы';

  @override
  String get workBreaksEmpty => 'Перерывов сегодня нет';

  @override
  String workBreakItem(String from, String to, String duration) {
    return '$from–$to · нет на месте $duration';
  }

  @override
  String workBreakOpen(String from) {
    return '$from – …';
  }

  @override
  String durationHM(int h, int m) {
    return '$h ч $m мин';
  }

  @override
  String durationM(int m) {
    return '$m мин';
  }

  @override
  String goalsCheckins(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Отмечено $n дня',
      many: 'Отмечено $n дней',
      few: 'Отмечено $n дня',
      one: 'Отмечен $n день',
    );
    return '$_temp0';
  }

  @override
  String get goalsDoneToday => 'Сделано сегодня';

  @override
  String get workArrive => 'Я на работе';

  @override
  String workArrivedAt(String time) {
    return 'Пришёл в $time';
  }

  @override
  String get workEditTime => 'Изменить время';

  @override
  String get workExact => 'Ровно по графику';

  @override
  String get workLeave => 'Ухожу';

  @override
  String workLeaveAt(String time) {
    return 'Уход в $time';
  }

  @override
  String workLeftAt(String time) {
    return 'Ушёл в $time';
  }

  @override
  String get workLogAnyway => 'Всё равно отметить';

  @override
  String get workLunchNote => 'С учётом обеда 45 мин';

  @override
  String workOvertime(String duration) {
    return '+$duration переработка';
  }

  @override
  String get workResetConfirm => 'Очистить время работы за этот день?';

  @override
  String get workResetDay => 'Сбросить день';

  @override
  String get workTitle => 'Рабочий день';

  @override
  String workUndertime(String duration) {
    return 'не хватает $duration';
  }

  @override
  String get workUndoLeave => 'Отменить уход';

  @override
  String get workWeekend => 'Выходной 🎉';

  @override
  String workWorked(String duration) {
    return 'Отработано $duration';
  }

  @override
  String get commonClear => 'Очистить';

  @override
  String get eventTitleRequired => 'Введите название.';

  @override
  String get notesClear => 'Очистить поиск';

  @override
  String get goalsTargetInvalid => 'Введите целое число, не меньше 1.';

  @override
  String get goalsTitleRequired => 'Введите название.';

  @override
  String get habitsNameRequired => 'Введите название.';

  @override
  String get appTitle => 'Daily';

  @override
  String get calAddEvent => '+ Событие';

  @override
  String get calNext => 'Следующий месяц';

  @override
  String get calNoItems => 'В этот день ничего нет.';

  @override
  String get calPrev => 'Предыдущий месяц';

  @override
  String get calToday => 'Сегодня';

  @override
  String get cityDefault => 'Минск';

  @override
  String get commonAdd => 'Добавить';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonDelete => 'Удалить';

  @override
  String get commonEdit => 'Изменить';

  @override
  String get commonNone => 'Нет';

  @override
  String get commonSave => 'Сохранить';

  @override
  String get commonUntitled => 'Без названия';

  @override
  String confirmDelete(String name) {
    return 'Удалить «$name»?';
  }

  @override
  String get confirmDiscard => 'Отменить несохранённые изменения?';

  @override
  String get eventDate => 'Дата';

  @override
  String get eventEditTitle => 'Изменить событие';

  @override
  String get eventNewTitle => 'Новое событие';

  @override
  String get eventNotes => 'Заметки';

  @override
  String get eventRepeat => 'Повтор';

  @override
  String get eventTime => 'Время (необязательно)';

  @override
  String get eventTitle => 'Название';

  @override
  String get eventType => 'Тип';

  @override
  String get fabNote => '+ заметка';

  @override
  String get goalsAdd => '+ Новая цель';

  @override
  String goalsDeadline(String date) {
    return 'Срок: $date';
  }

  @override
  String get goalsDeadlineOptional => 'Срок (необязательно)';

  @override
  String get goalsEditTitle => 'Изменить цель';

  @override
  String get goalsEmpty => 'Целей пока нет.';

  @override
  String get goalsHabit => 'Привычка';

  @override
  String get goalsHabitNone => 'Привычка не выбрана';

  @override
  String goalsHabitProgress(String done, String target) {
    return '$done из $target';
  }

  @override
  String get goalsHabitRequired => 'Выберите привычку для связи.';

  @override
  String get goalsManualValue => 'Прогресс';

  @override
  String goalsMilestoneCount(String done, String total) {
    return 'Выполнено $done из $total';
  }

  @override
  String get goalsMilestoneDeadline => 'Срок (необязательно)';

  @override
  String get goalsMilestoneTitle => 'Новый этап';

  @override
  String get goalsMilestones => 'Этапы';

  @override
  String get goalsMode => 'Отслеживание прогресса';

  @override
  String get goalsModeHabit => 'По привычке';

  @override
  String get goalsModeManual => 'Вручную (ползунок)';

  @override
  String get goalsModeMilestones => 'По этапам';

  @override
  String get goalsNewTitle => 'Новая цель';

  @override
  String get goalsNoDeadline => 'Без срока';

  @override
  String get goalsNoMilestones => 'Этапов пока нет.';

  @override
  String get goalsNoSection => 'Пока пусто.';

  @override
  String get goalsPickHabit => 'Выберите привычку';

  @override
  String get goalsProgress => 'Прогресс';

  @override
  String get goalsSectionBig => 'Большие цели';

  @override
  String get goalsSectionSmall => 'Небольшие цели';

  @override
  String get goalsSize => 'Размер';

  @override
  String get goalsSizeBig => 'Большая';

  @override
  String get goalsSizeSmall => 'Небольшая';

  @override
  String get goalsTarget => 'Цель (отметок)';

  @override
  String get goalsTitle => 'Название';

  @override
  String get greetAfternoon => 'Добрый день';

  @override
  String get greetEvening => 'Добрый вечер';

  @override
  String get greetMorning => 'Доброе утро';

  @override
  String get greetNight => 'Доброй ночи';

  @override
  String get habitsAdd => '+ Новая привычка';

  @override
  String habitsBest(String value) {
    return 'Рекорд: $value';
  }

  @override
  String get habitsDaily => 'Каждый день';

  @override
  String get habitsDays => 'Дни недели';

  @override
  String get habitsEditTitle => 'Изменить привычку';

  @override
  String get habitsEmpty => 'Привычек пока нет. Добавьте первую.';

  @override
  String get habitsIcon => 'Значок';

  @override
  String get habitsName => 'Название';

  @override
  String get habitsNewTitle => 'Новая привычка';

  @override
  String get habitsPickDay => 'Выберите хотя бы один день.';

  @override
  String get habitsSchedule => 'Расписание';

  @override
  String habitsStreak(String value) {
    return '🔥 $value';
  }

  @override
  String habitsToggleDay(String date) {
    return 'Отметить $date';
  }

  @override
  String get habitsWeekdays => 'По дням недели';

  @override
  String get langToggle => 'Сменить язык';

  @override
  String get navCalendar => 'Календарь';

  @override
  String get navGoals => 'Цели';

  @override
  String get navHabits => 'Привычки';

  @override
  String get navMain => 'Основная навигация';

  @override
  String get navNotes => 'Заметки';

  @override
  String get navToday => 'Сегодня';

  @override
  String get notesAdd => '+ Новая заметка';

  @override
  String get notesBody => 'Текст';

  @override
  String get notesEditTitle => 'Изменить заметку';

  @override
  String get notesEmpty => 'Заметок пока нет.';

  @override
  String get notesLink => 'Связать с';

  @override
  String get notesLinkEvent => 'Событие';

  @override
  String get notesLinkGoal => 'Цель';

  @override
  String get notesLinkHabit => 'Привычка';

  @override
  String get notesLinkItem => 'Элемент';

  @override
  String get notesLinkedMissing => 'Удалено';

  @override
  String notesLinkedTo(String name) {
    return 'Связано: $name';
  }

  @override
  String get notesNewTitle => 'Новая заметка';

  @override
  String get notesNoResults => 'Ничего не найдено.';

  @override
  String get notesSearch => 'Поиск по заметкам';

  @override
  String get notesTitle => 'Заголовок (необязательно)';

  @override
  String get notifChannelDeadlines => 'Сроки';

  @override
  String notifDeadlineBody(String date) {
    return 'Срок $date';
  }

  @override
  String notifDeadlineTomorrow(String title) {
    return 'Завтра срок: $title';
  }

  @override
  String notifDeadlineWeek(String title) {
    return 'Через неделю срок: $title';
  }

  @override
  String get quickDone => 'Готово';

  @override
  String get quickIdle => 'Сохраняется по мере ввода';

  @override
  String get quickPlaceholder => 'Запишите мысль…';

  @override
  String get quickSaved => 'Сохранено';

  @override
  String get quickSaving => 'Сохраняем…';

  @override
  String get quickTitle => 'Быстрая заметка';

  @override
  String get repeatDaily => 'Каждый день';

  @override
  String get repeatMonthly => 'Каждый месяц';

  @override
  String get repeatNone => 'Не повторяется';

  @override
  String get repeatWeekly => 'Каждую неделю';

  @override
  String get repeatYearly => 'Каждый год';

  @override
  String get seedBigGoal => 'Выучить испанский';

  @override
  String get seedBirthdayTitle => 'День рождения мамы';

  @override
  String get seedClassTitle => 'Английский язык';

  @override
  String get seedMs1 => 'Пройти базовый курс';

  @override
  String get seedMs2 => 'Поговорить 10 минут';

  @override
  String get seedMs3 => 'Сдать экзамен B1';

  @override
  String get seedNote =>
      'Идеи на выходные: прогуляться по старому городу, попробовать новую пекарню.';

  @override
  String get seedReadHabit => 'Читать 20 страниц';

  @override
  String get seedRunHabit => 'Бег';

  @override
  String get seedSmallGoal => 'Пробежать 20 раз';

  @override
  String get todayAgenda => 'Повестка дня';

  @override
  String get todayAgendaEmpty => 'На сегодня ничего не запланировано.';

  @override
  String get todayAllDay => 'Весь день';

  @override
  String get todayGoalDeadline => 'Срок цели';

  @override
  String get todayGoals => 'Активные цели';

  @override
  String get todayGoalsEmpty => 'Активных целей пока нет.';

  @override
  String get todayHabits => 'Привычки на сегодня';

  @override
  String get todayHabitsEmpty => 'Сегодня нет привычек.';

  @override
  String get todayMilestoneDeadline => 'Срок этапа';

  @override
  String get todayWeather => 'Погода';

  @override
  String get typeBirthday => 'День рождения';

  @override
  String get typeClass => 'Занятие';

  @override
  String get typeEvent => 'Событие';

  @override
  String get typeMeeting => 'Встреча';

  @override
  String get typeReminder => 'Напоминание';

  @override
  String unitDay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n дня',
      many: '$n дней',
      few: '$n дня',
      one: '$n день',
    );
    return '$_temp0';
  }

  @override
  String weatherCity(String city) {
    return 'Погода · $city';
  }

  @override
  String get weatherError => 'Не удалось загрузить погоду.';

  @override
  String weatherFallback(String city) {
    return 'Геолокация недоступна — показана погода: $city.';
  }

  @override
  String get weatherForecast => 'Прогноз на 5 дней';

  @override
  String get weatherLoading => 'Загружаем погоду…';

  @override
  String weatherOffline(String time) {
    return 'Нет сети: данные от $time.';
  }

  @override
  String get weatherRetry => 'Повторить';

  @override
  String weatherWind(String speed) {
    return 'Ветер $speed км/ч';
  }

  @override
  String get wxClear => 'Ясно';

  @override
  String get wxDrizzle => 'Морось';

  @override
  String get wxFog => 'Туман';

  @override
  String get wxFreezingDrizzle => 'Ледяная морось';

  @override
  String get wxFreezingRain => 'Ледяной дождь';

  @override
  String get wxMostlyClear => 'Преимущественно ясно';

  @override
  String get wxOvercast => 'Пасмурно';

  @override
  String get wxPartlyCloudy => 'Переменная облачность';

  @override
  String get wxRain => 'Дождь';

  @override
  String get wxShowers => 'Ливень';

  @override
  String get wxSnow => 'Снег';

  @override
  String get wxSnowGrains => 'Снежная крупа';

  @override
  String get wxSnowShowers => 'Снегопад';

  @override
  String get wxThunderHail => 'Гроза с градом';

  @override
  String get wxThunderstorm => 'Гроза';

  @override
  String get wxUnknown => 'Нет данных';
}
