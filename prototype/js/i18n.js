/* i18n: English and Russian dictionaries, plural rules, locale-aware names.
 * Exposes window.Daily.i18n. Plain script, no modules. */
(function () {
  'use strict';

  var root = (window.Daily = window.Daily || {});
  var LANG_KEY = 'daily.lang';
  var SUPPORTED = ['en', 'ru'];

  var dictionaries = {
    en: {
      'app.title': 'Daily',
      'lang.toggle': 'Switch language',
      'nav.today': 'Today',
      'nav.calendar': 'Calendar',
      'nav.habits': 'Habits',
      'nav.goals': 'Goals',
      'nav.notes': 'Notes',
      'fab.note': '+ note',

      'common.save': 'Save',
      'common.cancel': 'Cancel',
      'common.delete': 'Delete',
      'common.edit': 'Edit',
      'common.add': 'Add',
      'common.untitled': 'Untitled',
      'common.none': 'None',

      'greet.morning': 'Good morning',
      'greet.afternoon': 'Good afternoon',
      'greet.evening': 'Good evening',
      'greet.night': 'Good night',

      'today.weather': 'Weather',
      'today.agenda': 'Agenda',
      'today.agendaEmpty': 'Nothing planned for today.',
      'today.habits': 'Habits due today',
      'today.habitsEmpty': 'No habits due today.',
      'today.goals': 'Active goals',
      'today.goalsEmpty': 'No active goals yet.',
      'today.allDay': 'All day',
      'today.goalDeadline': 'Goal deadline',
      'today.milestoneDeadline': 'Milestone deadline',

      'weather.loading': 'Getting the weather…',
      'weather.error': 'Could not load the weather.',
      'weather.retry': 'Retry',
      'weather.offline': 'Offline: showing data from {time}.',
      'weather.fallback': 'Location unavailable: showing weather for {city}.',
      'weather.forecast': '5-day forecast',
      'weather.wind': 'Wind {speed} km/h',
      'city.default': 'Moscow',

      'wx.clear': 'Clear sky',
      'wx.mostlyClear': 'Mainly clear',
      'wx.partlyCloudy': 'Partly cloudy',
      'wx.overcast': 'Overcast',
      'wx.fog': 'Fog',
      'wx.drizzle': 'Drizzle',
      'wx.freezingDrizzle': 'Freezing drizzle',
      'wx.rain': 'Rain',
      'wx.freezingRain': 'Freezing rain',
      'wx.snow': 'Snow',
      'wx.snowGrains': 'Snow grains',
      'wx.showers': 'Rain showers',
      'wx.snowShowers': 'Snow showers',
      'wx.thunderstorm': 'Thunderstorm',
      'wx.thunderHail': 'Thunderstorm with hail',
      'wx.unknown': 'No data',

      'unit.day.one': '{n} day',
      'unit.day.few': '{n} days',
      'unit.day.many': '{n} days',
      'unit.day.other': '{n} days',

      'habits.add': '+ New habit',
      'habits.empty': 'No habits yet. Add one to start tracking.',
      'habits.streak': '🔥 {value}',
      'habits.best': 'Best: {value}',
      'habits.newTitle': 'New habit',
      'habits.editTitle': 'Edit habit',
      'habits.name': 'Name',
      'habits.icon': 'Icon',
      'habits.schedule': 'Schedule',
      'habits.daily': 'Every day',
      'habits.weekdays': 'Specific days',
      'habits.days': 'Days of the week',
      'habits.pickDay': 'Pick at least one day.',
      'habits.toggleDay': 'Toggle {date}',

      'cal.prev': 'Previous month',
      'cal.next': 'Next month',
      'cal.today': 'Today',
      'cal.addEvent': '+ Event',
      'cal.noItems': 'Nothing on this day.',

      'type.event': 'Event',
      'type.meeting': 'Meeting',
      'type.birthday': 'Birthday',
      'type.class': 'Class',
      'type.reminder': 'Reminder',

      'repeat.none': 'Does not repeat',
      'repeat.daily': 'Daily',
      'repeat.weekly': 'Weekly',
      'repeat.monthly': 'Monthly',
      'repeat.yearly': 'Yearly',

      'event.newTitle': 'New event',
      'event.editTitle': 'Edit event',
      'event.title': 'Title',
      'event.type': 'Type',
      'event.date': 'Date',
      'event.time': 'Time (optional)',
      'event.repeat': 'Repeat',
      'event.notes': 'Notes',

      'goals.add': '+ New goal',
      'goals.empty': 'No goals yet.',
      'goals.sectionBig': 'Big goals',
      'goals.sectionSmall': 'Small goals',
      'goals.noSection': 'Nothing here yet.',
      'goals.deadline': 'Deadline: {date}',
      'goals.noDeadline': 'No deadline',
      'goals.progress': 'Progress',
      'goals.milestones': 'Milestones',
      'goals.noMilestones': 'No milestones yet.',
      'goals.milestoneTitle': 'New milestone',
      'goals.milestoneDeadline': 'Deadline (optional)',
      'goals.milestoneCount': '{done} of {total} done',
      'goals.newTitle': 'New goal',
      'goals.editTitle': 'Edit goal',
      'goals.title': 'Title',
      'goals.size': 'Size',
      'goals.sizeBig': 'Big',
      'goals.sizeSmall': 'Small',
      'goals.deadlineOptional': 'Deadline (optional)',
      'goals.mode': 'Progress tracking',
      'goals.modeManual': 'Manual slider',
      'goals.modeMilestones': 'Milestones',
      'goals.modeHabit': 'Linked habit',
      'goals.manualValue': 'Progress',
      'goals.habit': 'Habit',
      'goals.pickHabit': 'Choose a habit',
      'goals.target': 'Target (check-ins)',
      'goals.habitProgress': '{done} of {target}',
      'goals.habitNone': 'No habit selected',
      'goals.habitRequired': 'Choose a habit to link.',

      'notes.add': '+ New note',
      'notes.search': 'Search notes',
      'notes.empty': 'No notes yet.',
      'notes.noResults': 'No notes match your search.',
      'notes.newTitle': 'New note',
      'notes.editTitle': 'Edit note',
      'notes.title': 'Title (optional)',
      'notes.body': 'Note',
      'notes.link': 'Link to',
      'notes.linkItem': 'Item',
      'notes.linkEvent': 'Event',
      'notes.linkHabit': 'Habit',
      'notes.linkGoal': 'Goal',
      'notes.linkedTo': 'Linked to: {name}',
      'notes.linkedMissing': 'Deleted item',

      'quick.title': 'Quick note',
      'quick.placeholder': 'Type a thought…',
      'quick.saving': 'Saving…',
      'quick.saved': 'Saved',
      'quick.idle': 'Saves as you type',
      'quick.done': 'Done',

      'confirm.delete': 'Delete “{name}”?',
      'confirm.discard': 'Discard unsaved changes?',
      'nav.main': 'Main navigation',

      'seed.classTitle': 'English class',
      'seed.birthdayTitle': 'Mom’s birthday',
      'seed.readHabit': 'Read 20 pages',
      'seed.runHabit': 'Run',
      'seed.bigGoal': 'Learn Spanish',
      'seed.ms1': 'Finish the basics course',
      'seed.ms2': 'Hold a 10-minute chat',
      'seed.ms3': 'Pass the B1 exam',
      'seed.smallGoal': 'Run 20 times',
      'seed.note': 'Ideas for the weekend: visit the old town, try the new bakery.'
    },

    ru: {
      'app.title': 'Daily',
      'lang.toggle': 'Сменить язык',
      'nav.today': 'Сегодня',
      'nav.calendar': 'Календарь',
      'nav.habits': 'Привычки',
      'nav.goals': 'Цели',
      'nav.notes': 'Заметки',
      'fab.note': '+ заметка',

      'common.save': 'Сохранить',
      'common.cancel': 'Отмена',
      'common.delete': 'Удалить',
      'common.edit': 'Изменить',
      'common.add': 'Добавить',
      'common.untitled': 'Без названия',
      'common.none': 'Нет',

      'greet.morning': 'Доброе утро',
      'greet.afternoon': 'Добрый день',
      'greet.evening': 'Добрый вечер',
      'greet.night': 'Доброй ночи',

      'today.weather': 'Погода',
      'today.agenda': 'Повестка дня',
      'today.agendaEmpty': 'На сегодня ничего не запланировано.',
      'today.habits': 'Привычки на сегодня',
      'today.habitsEmpty': 'Сегодня нет привычек.',
      'today.goals': 'Активные цели',
      'today.goalsEmpty': 'Активных целей пока нет.',
      'today.allDay': 'Весь день',
      'today.goalDeadline': 'Срок цели',
      'today.milestoneDeadline': 'Срок этапа',

      'weather.loading': 'Загружаем погоду…',
      'weather.error': 'Не удалось загрузить погоду.',
      'weather.retry': 'Повторить',
      'weather.offline': 'Нет сети: данные от {time}.',
      'weather.fallback': 'Геолокация недоступна: погода для {city}.',
      'weather.forecast': 'Прогноз на 5 дней',
      'weather.wind': 'Ветер {speed} км/ч',
      'city.default': 'Москва',

      'wx.clear': 'Ясно',
      'wx.mostlyClear': 'Преимущественно ясно',
      'wx.partlyCloudy': 'Переменная облачность',
      'wx.overcast': 'Пасмурно',
      'wx.fog': 'Туман',
      'wx.drizzle': 'Морось',
      'wx.freezingDrizzle': 'Ледяная морось',
      'wx.rain': 'Дождь',
      'wx.freezingRain': 'Ледяной дождь',
      'wx.snow': 'Снег',
      'wx.snowGrains': 'Снежная крупа',
      'wx.showers': 'Ливень',
      'wx.snowShowers': 'Снегопад',
      'wx.thunderstorm': 'Гроза',
      'wx.thunderHail': 'Гроза с градом',
      'wx.unknown': 'Нет данных',

      'unit.day.one': '{n} день',
      'unit.day.few': '{n} дня',
      'unit.day.many': '{n} дней',
      'unit.day.other': '{n} дня',

      'habits.add': '+ Новая привычка',
      'habits.empty': 'Привычек пока нет. Добавьте первую.',
      'habits.streak': '🔥 {value}',
      'habits.best': 'Рекорд: {value}',
      'habits.newTitle': 'Новая привычка',
      'habits.editTitle': 'Изменить привычку',
      'habits.name': 'Название',
      'habits.icon': 'Значок',
      'habits.schedule': 'Расписание',
      'habits.daily': 'Каждый день',
      'habits.weekdays': 'По дням недели',
      'habits.days': 'Дни недели',
      'habits.pickDay': 'Выберите хотя бы один день.',
      'habits.toggleDay': 'Отметить {date}',

      'cal.prev': 'Предыдущий месяц',
      'cal.next': 'Следующий месяц',
      'cal.today': 'Сегодня',
      'cal.addEvent': '+ Событие',
      'cal.noItems': 'В этот день ничего нет.',

      'type.event': 'Событие',
      'type.meeting': 'Встреча',
      'type.birthday': 'День рождения',
      'type.class': 'Занятие',
      'type.reminder': 'Напоминание',

      'repeat.none': 'Не повторяется',
      'repeat.daily': 'Каждый день',
      'repeat.weekly': 'Каждую неделю',
      'repeat.monthly': 'Каждый месяц',
      'repeat.yearly': 'Каждый год',

      'event.newTitle': 'Новое событие',
      'event.editTitle': 'Изменить событие',
      'event.title': 'Название',
      'event.type': 'Тип',
      'event.date': 'Дата',
      'event.time': 'Время (необязательно)',
      'event.repeat': 'Повтор',
      'event.notes': 'Заметки',

      'goals.add': '+ Новая цель',
      'goals.empty': 'Целей пока нет.',
      'goals.sectionBig': 'Большие цели',
      'goals.sectionSmall': 'Небольшие цели',
      'goals.noSection': 'Пока пусто.',
      'goals.deadline': 'Срок: {date}',
      'goals.noDeadline': 'Без срока',
      'goals.progress': 'Прогресс',
      'goals.milestones': 'Этапы',
      'goals.noMilestones': 'Этапов пока нет.',
      'goals.milestoneTitle': 'Новый этап',
      'goals.milestoneDeadline': 'Срок (необязательно)',
      'goals.milestoneCount': 'Выполнено {done} из {total}',
      'goals.newTitle': 'Новая цель',
      'goals.editTitle': 'Изменить цель',
      'goals.title': 'Название',
      'goals.size': 'Размер',
      'goals.sizeBig': 'Большая',
      'goals.sizeSmall': 'Небольшая',
      'goals.deadlineOptional': 'Срок (необязательно)',
      'goals.mode': 'Отслеживание прогресса',
      'goals.modeManual': 'Вручную (ползунок)',
      'goals.modeMilestones': 'По этапам',
      'goals.modeHabit': 'По привычке',
      'goals.manualValue': 'Прогресс',
      'goals.habit': 'Привычка',
      'goals.pickHabit': 'Выберите привычку',
      'goals.target': 'Цель (отметок)',
      'goals.habitProgress': '{done} из {target}',
      'goals.habitNone': 'Привычка не выбрана',
      'goals.habitRequired': 'Выберите привычку для связи.',

      'notes.add': '+ Новая заметка',
      'notes.search': 'Поиск по заметкам',
      'notes.empty': 'Заметок пока нет.',
      'notes.noResults': 'Ничего не найдено.',
      'notes.newTitle': 'Новая заметка',
      'notes.editTitle': 'Изменить заметку',
      'notes.title': 'Заголовок (необязательно)',
      'notes.body': 'Текст',
      'notes.link': 'Связать с',
      'notes.linkItem': 'Элемент',
      'notes.linkEvent': 'Событие',
      'notes.linkHabit': 'Привычка',
      'notes.linkGoal': 'Цель',
      'notes.linkedTo': 'Связано: {name}',
      'notes.linkedMissing': 'Удалено',

      'quick.title': 'Быстрая заметка',
      'quick.placeholder': 'Запишите мысль…',
      'quick.saving': 'Сохраняем…',
      'quick.saved': 'Сохранено',
      'quick.idle': 'Сохраняется по мере ввода',
      'quick.done': 'Готово',

      'confirm.delete': 'Удалить «{name}»?',
      'confirm.discard': 'Отменить несохранённые изменения?',
      'nav.main': 'Основная навигация',

      'seed.classTitle': 'Английский язык',
      'seed.birthdayTitle': 'День рождения мамы',
      'seed.readHabit': 'Читать 20 страниц',
      'seed.runHabit': 'Бег',
      'seed.bigGoal': 'Выучить испанский',
      'seed.ms1': 'Пройти базовый курс',
      'seed.ms2': 'Поговорить 10 минут',
      'seed.ms3': 'Сдать экзамен B1',
      'seed.smallGoal': 'Пробежать 20 раз',
      'seed.note': 'Идеи на выходные: прогуляться по старому городу, попробовать новую пекарню.'
    }
  };

  var current = 'en';

  function detectLang() {
    var saved = null;
    try {
      saved = window.localStorage.getItem(LANG_KEY);
    } catch (e) {
      saved = null;
    }
    if (SUPPORTED.indexOf(saved) !== -1) return saved;
    var nav = String((window.navigator && (navigator.language || navigator.userLanguage)) || 'en').toLowerCase();
    return nav.indexOf('ru') === 0 ? 'ru' : 'en';
  }

  /* t(key, params): looks up the active language, falls back to English, then to the key.
   * {name} placeholders are replaced from params. */
  function t(key, params) {
    var table = dictionaries[current] || dictionaries.en;
    var s = table[key];
    if (s === undefined) s = dictionaries.en[key];
    if (s === undefined) return key;
    if (params) {
      s = s.replace(/\{(\w+)\}/g, function (m, name) {
        return Object.prototype.hasOwnProperty.call(params, name) ? String(params[name]) : m;
      });
    }
    return s;
  }

  /* Plural category: 'one' | 'few' | 'many' | 'other'. Russian rules, English one/other. */
  function pluralCategory(n, lang) {
    var l = lang || current;
    var num = Number(n);
    if (l === 'ru') {
      if (num % 1 !== 0) return 'other';
      var a = Math.abs(num);
      var m10 = a % 10;
      var m100 = a % 100;
      if (m10 === 1 && m100 !== 11) return 'one';
      if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'few';
      return 'many';
    }
    return num === 1 ? 'one' : 'other';
  }

  /* plural(n, forms): forms = {one, few, many, other}; returns the chosen string (no substitution). */
  function plural(n, forms) {
    var s = forms[pluralCategory(n)];
    return s !== undefined ? s : forms.other;
  }

  /* tCount(baseKey, n, params): picks baseKey.one/.few/.many/.other and fills {n}. */
  function tCount(baseKey, n, params) {
    var p = {};
    if (params) {
      Object.keys(params).forEach(function (k) { p[k] = params[k]; });
    }
    p.n = n;
    return t(baseKey + '.' + pluralCategory(n), p);
  }

  function getLang() {
    return current;
  }

  var listeners = [];

  function setLang(lang) {
    if (SUPPORTED.indexOf(lang) === -1) return;
    current = lang;
    try {
      window.localStorage.setItem(LANG_KEY, lang);
    } catch (e) {
      /* storage unavailable: keep in memory only */
    }
    try {
      document.documentElement.setAttribute('lang', lang);
    } catch (e) {
      /* ignore */
    }
    listeners.slice().forEach(function (fn) {
      try {
        fn(lang);
      } catch (e) {
        if (window.console) console.error(e);
      }
    });
  }

  function onChange(fn) {
    listeners.push(fn);
  }

  function locale() {
    return current === 'ru' ? 'ru-RU' : 'en-US';
  }

  /* Week start: always Monday (1), so the calendar looks the same in every language. */
  function weekStartsOn() {
    return 1;
  }

  function formatDate(date, opts) {
    var options = opts || { day: 'numeric', month: 'short' };
    try {
      return new Intl.DateTimeFormat(locale(), options).format(date);
    } catch (e) {
      return date.toDateString();
    }
  }

  /* Uppercases the first character only (Intl returns lowercase Russian names). */
  function capFirst(s) {
    var str = String(s == null ? '' : s);
    return str.charAt(0).toUpperCase() + str.slice(1);
  }

  /* weekdayNames(style): array indexed by JS getDay() (0 = Sunday), first letter capitalized. */
  function weekdayNames(style) {
    var out = [];
    for (var i = 0; i < 7; i++) {
      // 2024-01-07 was a Sunday.
      out.push(capFirst(formatDate(new Date(2024, 0, 7 + i), { weekday: style || 'short' })));
    }
    return out;
  }

  /* monthName(monthIndex, style): standalone month name, monthIndex 0-11. */
  function monthName(month, style) {
    return formatDate(new Date(2024, month, 1), { month: style || 'long' });
  }

  var stored = detectLang();
  current = stored;
  try {
    document.documentElement.setAttribute('lang', current);
  } catch (e) {
    /* ignore */
  }

  root.i18n = {
    SUPPORTED: SUPPORTED.slice(),
    dictionaries: dictionaries,
    t: t,
    plural: plural,
    pluralCategory: pluralCategory,
    tCount: tCount,
    setLang: setLang,
    getLang: getLang,
    onChange: onChange,
    locale: locale,
    weekStartsOn: weekStartsOn,
    formatDate: formatDate,
    weekdayNames: weekdayNames,
    monthName: monthName,
    capFirst: capFirst
  };
})();
