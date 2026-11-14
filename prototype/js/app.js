/* App: hash routing, screens, dialogs, event delegation. Exposes window.Daily.app.
 * Depends on Daily.i18n, Daily.logic, Daily.store, Daily.weather. */
(function () {
  'use strict';

  var D = window.Daily;
  var i18n = D.i18n;
  var store = D.store;
  var logic = D.logic;
  var weatherApi = D.weather;
  var t = i18n.t;

  var ROUTES = ['today', 'calendar', 'habits', 'goals', 'notes'];
  var TYPE_ICON = { event: '📌', meeting: '👥', birthday: '🎂', class: '📚', reminder: '⏰' };
  var MODE_KEY = { manual: 'goals.modeManual', milestones: 'goals.modeMilestones', habit: 'goals.modeHabit' };
  var LINK_KEY = { event: 'notes.linkEvent', habit: 'notes.linkHabit', goal: 'notes.linkGoal' };
  var LONG_DAY = { weekday: 'long', day: 'numeric', month: 'long' };
  var SHORT_DAY = { day: 'numeric', month: 'short' };

  var state = {
    route: 'today',
    calendar: null, // {year, month, selected}
    notesSearch: '',
    weather: { status: 'idle', result: null }
  };
  var editing = { eventId: null, habitId: null, goalId: null, noteId: null };
  var quick = { id: null, timer: null };
  var pendingRender = false;

  /* ---------- Small helpers ---------- */

  function $(id) {
    return document.getElementById(id);
  }

  function esc(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function fmt(date, opts) {
    return i18n.formatDate(date, opts);
  }

  function fmtKey(key, opts) {
    var d = logic.fromDateKey(key);
    return d ? fmt(d, opts || SHORT_DAY) : '';
  }

  function fmtDateTime(iso) {
    return fmt(new Date(iso), { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });
  }

  function fmtTemp(v) {
    return v == null ? '–' : Math.round(v) + '°';
  }

  function todayKey() {
    return logic.toDateKey(new Date());
  }

  function firstLine(body) {
    var lines = String(body || '').split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].trim()) return lines[i].trim();
    }
    return '';
  }

  function streakLabel(n) {
    return t('habits.streak', { value: i18n.tCount('unit.day', n) });
  }

  function greeting(d) {
    var h = d.getHours();
    if (h < 5) return t('greet.night');
    if (h < 12) return t('greet.morning');
    if (h < 17) return t('greet.afternoon');
    if (h < 22) return t('greet.evening');
    return t('greet.night');
  }

  function card(title, body) {
    return '<section class="card"><h2 class="card-title">' + esc(title) + '</h2>' + body + '</section>';
  }

  function progressHtml(p) {
    var v = Math.max(0, Math.min(100, Math.round(p)));
    return (
      '<div class="progress-row">' +
      '<div class="bar" role="progressbar" aria-label="' + esc(t('goals.progress')) + '" aria-valuemin="0" aria-valuemax="100" aria-valuenow="' + v + '">' +
      '<div class="bar-fill" style="width: ' + v + '%"></div></div>' +
      '<span class="bar-label">' + v + '%</span></div>'
    );
  }

  function isDoneOn(habitId, key, logs) {
    return logs.some(function (l) {
      return l.habitId === habitId && l.dateKey === key;
    });
  }

  function linkedNoteCount(type, id) {
    return store.list('notes').filter(function (n) {
      return n.linkedType === type && n.linkedId === id;
    }).length;
  }

  function linkedBadge(type, id) {
    var n = linkedNoteCount(type, id);
    return n ? '<span class="badge">📝 ' + n + '</span>' : '';
  }

  function linkedName(type, id) {
    var item = null;
    if (type === 'event') item = store.get('events', id);
    else if (type === 'habit') item = store.get('habits', id);
    else if (type === 'goal') item = store.get('goals', id);
    return item ? item.title || item.name || t('common.untitled') : null;
  }

  function linkedLabel(n) {
    if (!n.linkedType || !n.linkedId) return null;
    var name = linkedName(n.linkedType, n.linkedId);
    var typeLabel = LINK_KEY[n.linkedType] ? t(LINK_KEY[n.linkedType]) : '';
    return t('notes.linkedTo', { name: name ? typeLabel + ': ' + name : t('notes.linkedMissing') });
  }

  function unlinkNotes(type, id) {
    store.list('notes').forEach(function (n) {
      if (n.linkedType === type && n.linkedId === id) {
        store.update('notes', n.id, { linkedType: null, linkedId: null });
      }
    });
  }

  /* ---------- Dialog plumbing ---------- */

  function isDialogOpen() {
    return !!document.querySelector('dialog[open]');
  }

  function isTyping() {
    var el = document.activeElement;
    if (!el) return false;
    if (el.tagName === 'TEXTAREA') return true;
    if (el.tagName === 'INPUT') {
      return ['checkbox', 'radio', 'button', 'submit', 'range', 'color', 'file'].indexOf(el.type) === -1;
    }
    return false;
  }

  function blurActive() {
    var el = document.activeElement;
    if (el && typeof el.blur === 'function') el.blur();
  }

  /* Form dialogs that can lose typed input. The quick note autosaves, so it is not guarded. */
  var GUARDED = ['event-dialog', 'habit-dialog', 'goal-dialog', 'note-dialog'];
  var snapshots = {};

  function formSnapshot(id) {
    var d = $(id);
    if (!d) return '';
    var parts = [];
    d.querySelectorAll('input, select, textarea').forEach(function (el) {
      parts.push(el.type === 'checkbox' ? (el.checked ? '1' : '0') : el.value);
    });
    return parts.join('\u0001');
  }

  function isDirty(id) {
    return GUARDED.indexOf(id) !== -1 && snapshots[id] !== undefined && formSnapshot(id) !== snapshots[id];
  }

  /* Returns false if the user chose to keep editing. */
  function confirmDiscard(id) {
    return !isDirty(id) || window.confirm(t('confirm.discard'));
  }

  function requestClose(id) {
    if (confirmDiscard(id)) closeDialog(id);
  }

  /* Custom slider fill: CSS draws the fill up to the thumb centre using --p (0..100). */
  function setRangeFill(el) {
    if (!el) return;
    var min = Number(el.min) || 0;
    var max = Number(el.max) || 100;
    var p = max > min ? ((Number(el.value) - min) / (max - min)) * 100 : 0;
    el.style.setProperty('--p', String(Math.max(0, Math.min(100, p))));
  }

  function openDialog(id) {
    var d = $(id);
    if (!d || d.open) return;
    if (D.select) D.select.sync(d);
    if (typeof d.showModal === 'function') {
      d.showModal();
    } else {
      d.setAttribute('open', '');
    }
    if (GUARDED.indexOf(id) !== -1) snapshots[id] = formSnapshot(id);
  }

  function closeDialog(id) {
    var d = $(id);
    if (!d || !d.open) return;
    if (typeof d.close === 'function') {
      d.close(); // 'close' listener runs onDialogClosed
    } else {
      d.removeAttribute('open');
      onDialogClosed(id);
    }
  }

  function onDialogClosed(id) {
    delete snapshots[id];
    if (id === 'quick-dialog') finishQuick();
    if (id === 'event-dialog') editing.eventId = null;
    if (id === 'habit-dialog') editing.habitId = null;
    if (id === 'goal-dialog') editing.goalId = null;
    if (id === 'note-dialog') editing.noteId = null;
    flushPending();
  }

  /* ---------- Rendering control ---------- */

  function scheduleRender() {
    if (isDialogOpen() || isTyping()) {
      pendingRender = true;
      return;
    }
    render();
  }

  function flushPending() {
    if (pendingRender && !isDialogOpen() && !isTyping()) render();
  }

  function updateNav() {
    document.querySelectorAll('.nav-btn').forEach(function (b) {
      var on = b.getAttribute('data-route') === state.route;
      b.classList.toggle('active', on);
      if (on) {
        b.setAttribute('aria-current', 'page');
      } else {
        b.removeAttribute('aria-current');
      }
    });
  }

  function applyStatic() {
    document.querySelectorAll('[data-i18n]').forEach(function (el) {
      el.textContent = t(el.getAttribute('data-i18n'));
    });
    document.querySelectorAll('[data-i18n-placeholder]').forEach(function (el) {
      el.setAttribute('placeholder', t(el.getAttribute('data-i18n-placeholder')));
    });
    document.querySelectorAll('[data-i18n-aria-label]').forEach(function (el) {
      el.setAttribute('aria-label', t(el.getAttribute('data-i18n-aria-label')));
    });
    var wd = i18n.weekdayNames('short');
    document.querySelectorAll('[data-weekday]').forEach(function (el) {
      el.textContent = wd[Number(el.getAttribute('data-weekday'))];
    });
    var picks = document.querySelector('.day-picks');
    if (picks) {
      var ws = i18n.weekStartsOn();
      for (var k = 0; k < 7; k++) {
        var cb = picks.querySelector('input[value="' + ((ws + k) % 7) + '"]');
        if (cb) picks.appendChild(cb.closest('label'));
      }
    }
    document.title = t('app.title');
    $('lang-toggle').textContent = i18n.getLang().toUpperCase();
    document.documentElement.setAttribute('lang', i18n.getLang());
  }

  /* Milestone drafts (goalId -> {title, deadline}) survive background re-renders. */
  var msDrafts = {};

  function render() {
    pendingRender = false;
    updateNav();
    var focus = captureFocus();
    var fn = VIEWS[state.route] || viewToday;
    $('view').innerHTML = fn();
    restoreDrafts();
    restoreFocus(focus);
  }

  function captureFocus() {
    var a = document.activeElement;
    if (!a || !a.closest || !a.closest('#view')) return null;
    if (a.tagName !== 'INPUT' && a.tagName !== 'TEXTAREA') return null;
    var info = { id: a.id || '', name: a.name || '', goal: '', start: null, end: null };
    var form = a.closest('form[data-form="milestone"]');
    if (form) info.goal = form.getAttribute('data-goal') || '';
    try {
      info.start = a.selectionStart;
      info.end = a.selectionEnd;
    } catch (e) {
      /* input type without selection support */
    }
    return info;
  }

  function restoreDrafts() {
    document.querySelectorAll('form[data-form="milestone"]').forEach(function (f) {
      var dr = msDrafts[f.getAttribute('data-goal')];
      if (!dr) return;
      f.elements.title.value = dr.title;
      f.elements.deadline.value = dr.deadline;
    });
  }

  function restoreFocus(info) {
    if (!info) return;
    var el = null;
    if (info.id) {
      el = $(info.id);
    } else if (info.goal) {
      document.querySelectorAll('form[data-form="milestone"]').forEach(function (f) {
        if (!el && f.getAttribute('data-goal') === info.goal) el = f.elements[info.name] || null;
      });
    }
    if (!el || typeof el.focus !== 'function') return;
    el.focus();
    try {
      if (info.start != null) el.setSelectionRange(info.start, info.end);
    } catch (e) {
      /* ignore */
    }
  }

  function rememberMilestoneDraft(el) {
    var form = el.closest ? el.closest('form[data-form="milestone"]') : null;
    if (!form) return false;
    msDrafts[form.getAttribute('data-goal')] = {
      title: form.elements.title.value,
      deadline: form.elements.deadline.value
    };
    return true;
  }

  /* ---------- Agenda (shared by Today and Calendar) ---------- */

  function agendaItems(dateKey) {
    var items = [];
    logic.occurrencesInRange(store.list('events'), dateKey, dateKey).forEach(function (o) {
      var ev = o.event;
      items.push({
        kind: 'event',
        id: ev.id,
        time: ev.time || null,
        title: ev.title,
        sub: t('type.' + ev.type),
        icon: TYPE_ICON[ev.type] || '📌'
      });
    });

    var goals = store.list('goals');
    goals.forEach(function (g) {
      if (g.deadline === dateKey) {
        items.push({ kind: 'goal', id: g.id, time: null, title: g.title, sub: t('today.goalDeadline'), icon: '🎯' });
      }
    });

    store.list('milestones').forEach(function (m) {
      if (m.deadline === dateKey && !m.done) {
        var g = goals.find(function (x) {
          return x.id === m.goalId;
        });
        items.push({
          kind: 'milestone',
          id: m.id,
          time: null,
          title: m.title,
          sub: (g ? g.title + ' · ' : '') + t('today.milestoneDeadline'),
          icon: '🔹'
        });
      }
    });

    items.sort(function (a, b) {
      if (!!a.time !== !!b.time) return a.time ? 1 : -1;
      if (a.time && b.time && a.time !== b.time) return a.time < b.time ? -1 : 1;
      return 0;
    });
    return items;
  }

  function agendaHtml(dateKey, withActions, emptyKey) {
    var items = agendaItems(dateKey);
    if (!items.length) return '<p class="empty">' + esc(t(emptyKey)) + '</p>';
    return (
      '<ul class="list">' +
      items
        .map(function (it) {
          var actions = '';
          if (withActions && it.kind === 'event') {
            actions =
              '<div class="item-actions">' +
              '<button type="button" class="btn btn-text btn-small" data-action="event-edit" data-id="' + esc(it.id) + '">' + esc(t('common.edit')) + '</button>' +
              '<button type="button" class="btn btn-danger btn-small" data-action="event-delete" data-id="' + esc(it.id) + '">' + esc(t('common.delete')) + '</button>' +
              '</div>';
          }
          return (
            '<li class="item">' +
            '<span class="item-time">' + esc(it.time || t('today.allDay')) + '</span>' +
            '<span class="item-icon" aria-hidden="true">' + esc(it.icon) + '</span>' +
            '<div class="item-main"><div class="item-title">' + esc(it.title) + '</div>' +
            '<div class="item-sub">' + esc(it.sub) + '</div></div>' +
            actions +
            '</li>'
          );
        })
        .join('') +
      '</ul>'
    );
  }

  /* ---------- Weather ---------- */

  function weatherCardHtml() {
    var title = t('today.weather');
    var w = state.weather;
    if (w.status === 'idle' || w.status === 'loading') {
      return card(title, '<p class="muted">' + esc(t('weather.loading')) + '</p>');
    }
    var r = w.result;
    if (!r || !r.ok) {
      return card(
        title,
        '<p class="error">' + esc(t('weather.error')) + '</p>' +
        '<div class="item-actions"><button type="button" class="btn btn-tonal btn-small" data-action="weather-retry">' + esc(t('weather.retry')) + '</button></div>'
      );
    }

    var cur = r.data.current;
    var wx = weatherApi.describeCode(cur.code);
    var notices = '';
    if (r.fallback) {
      notices += '<p class="notice">' + esc(t('weather.fallback', { city: t('city.default') })) + '</p>';
    }
    if (r.offline) {
      notices += '<p class="notice">' + esc(t('weather.offline', { time: fmtDateTime(r.fetchedAt) })) + '</p>';
    }

    var body =
      notices +
      '<div class="weather-now">' +
      '<span class="weather-emoji" aria-hidden="true">' + wx.emoji + '</span>' +
      '<div><div class="weather-temp">' + fmtTemp(cur.temp) + '</div>' +
      '<div class="weather-desc">' + esc(t(wx.key)) + ' · ' +
      esc(t('weather.wind', { speed: cur.wind == null ? '–' : Math.round(cur.wind) })) + '</div></div></div>';

    var days = r.data.daily.slice(0, 5).filter(function (d) {
      return logic.fromDateKey(d.date) !== null;
    });
    if (days.length) {
      body +=
        '<p class="subhead">' + esc(t('weather.forecast')) + '</p>' +
        '<ul class="forecast">' +
        days
          .map(function (d) {
            var dw = weatherApi.describeCode(d.code);
            return (
              '<li><span class="f-day">' + esc(fmtKey(d.date, { weekday: 'short' })) + '</span>' +
              '<span class="f-emoji" aria-hidden="true">' + dw.emoji + '</span>' +
              '<span class="f-temps">' + fmtTemp(d.max) + ' / ' + fmtTemp(d.min) + '</span></li>'
            );
          })
          .join('') +
        '</ul>';
    }
    return card(title, body);
  }

  var weatherToken = 0;

  function loadWeather(force) {
    // A forced refresh (Retry) always starts a new request; a background load waits for the current one.
    if (state.weather.status === 'loading' && !force) return;
    var token = ++weatherToken;
    state.weather = { status: 'loading', result: null };
    scheduleRender();
    weatherApi.get({ force: !!force }).then(
      function (res) {
        if (token !== weatherToken) return;
        state.weather = { status: res.ok ? 'ready' : 'error', result: res };
        scheduleRender();
      },
      function () {
        if (token !== weatherToken) return;
        state.weather = { status: 'error', result: { ok: false } };
        scheduleRender();
      }
    );
  }

  /* ---------- Habits data helpers ---------- */

  function habitsList() {
    return store.list('habits');
  }

  function toggleHabitDay(habitId, key) {
    if (!habitId || !key) return;
    var hit = store.list('habitLogs').find(function (l) {
      return l.habitId === habitId && l.dateKey === key;
    });
    if (hit) {
      store.remove('habitLogs', hit.id);
    } else {
      store.add('habitLogs', { habitId: habitId, dateKey: key });
    }
  }

  function habitsDueHtml(key) {
    var logs = store.list('habitLogs');
    var due = habitsList().filter(function (h) {
      return logic.isDue(h, key);
    });
    if (!due.length) return '<p class="empty">' + esc(t('today.habitsEmpty')) + '</p>';
    return (
      '<ul class="list">' +
      due
        .map(function (h) {
          var done = isDoneOn(h.id, key, logs);
          var streak = logic.currentStreak(h, logs, key);
          return (
            '<li class="item">' +
            '<button type="button" class="check' + (done ? ' on' : '') + '" data-action="habit-toggle" data-id="' + esc(h.id) +
            '" data-key="' + esc(key) + '" aria-pressed="' + (done ? 'true' : 'false') + '" aria-label="' + esc(h.name) + '">' +
            (done ? '✓' : '') + '</button>' +
            '<span class="item-icon" aria-hidden="true">' + esc(h.icon) + '</span>' +
            '<div class="item-main"><div class="item-title">' + esc(h.name) + '</div>' +
            '<div class="item-sub">' + esc(streakLabel(streak)) + '</div></div>' +
            '</li>'
          );
        })
        .join('') +
      '</ul>'
    );
  }

  /* ---------- Goals data helpers ---------- */

  function goalsWithProgress() {
    var ms = store.list('milestones');
    var logs = store.list('habitLogs');
    var habits = store.list('habits');
    return store.list('goals').map(function (g) {
      var habit = null;
      if (g.habitId) {
        habit = habits.find(function (h) {
          return h.id === g.habitId;
        }) || null;
      }
      var seen = {};
      var count = 0;
      if (habit) {
        logs.forEach(function (l) {
          if (l.habitId === habit.id && !seen[l.dateKey]) {
            seen[l.dateKey] = true;
            count += 1;
          }
        });
      }
      return {
        goal: g,
        progress: logic.goalProgress(g, ms, logs),
        milestones: ms.filter(function (m) {
          return m.goalId === g.id;
        }),
        habit: habit,
        count: count
      };
    });
  }

  function topGoalsHtml() {
    var list = goalsWithProgress().filter(function (x) {
      return x.progress < 100;
    });
    list.sort(function (a, b) {
      if (a.goal.size !== b.goal.size) return a.goal.size === 'big' ? -1 : 1;
      var da = a.goal.deadline || '9999-99-99';
      var db = b.goal.deadline || '9999-99-99';
      return da < db ? -1 : da > db ? 1 : 0;
    });
    list = list.slice(0, 3);
    if (!list.length) return '<p class="empty">' + esc(t('today.goalsEmpty')) + '</p>';
    return (
      '<ul class="list">' +
      list
        .map(function (x) {
          return (
            '<li class="item"><div class="item-main"><div class="item-title">' + esc(x.goal.title) + '</div>' +
            progressHtml(x.progress) + '</div></li>'
          );
        })
        .join('') +
      '</ul>'
    );
  }

  /* ---------- Notes helpers ---------- */

  function byUpdatedDesc(a, b) {
    var x = a.updatedAt || '';
    var y = b.updatedAt || '';
    if (x === y) return 0;
    return x < y ? 1 : -1;
  }

  function notesResultsHtml() {
    var all = store.list('notes').sort(byUpdatedDesc);
    if (!all.length) return '<p class="empty">' + esc(t('notes.empty')) + '</p>';
    var q = state.notesSearch.trim().toLowerCase();
    var shown = q
      ? all.filter(function (n) {
          return (String(n.title || '') + ' ' + String(n.body || '')).toLowerCase().indexOf(q) !== -1;
        })
      : all;
    if (!shown.length) return '<p class="empty">' + esc(t('notes.noResults')) + '</p>';

    return (
      '<ul class="note-list">' +
      shown
        .map(function (n) {
          var lines = String(n.body || '')
            .split('\n')
            .map(function (l) {
              return l.trim();
            })
            .filter(Boolean);
          var title = n.title || lines[0] || t('common.untitled');
          var rest = n.title ? lines.join(' ') : lines.slice(1).join(' ');
          var linked = linkedLabel(n);
          return (
            '<li><button type="button" class="note-item" data-action="note-edit" data-id="' + esc(n.id) + '">' +
            '<span class="note-title">' + esc(title) + '</span>' +
            (rest ? '<span class="note-preview">' + esc(rest) + '</span>' : '') +
            '<span class="note-meta"><span>' + esc(fmt(new Date(n.updatedAt), SHORT_DAY)) + '</span>' +
            (linked ? '<span class="badge">' + esc(linked) + '</span>' : '') +
            '</span></button></li>'
          );
        })
        .join('') +
      '</ul>'
    );
  }

  /* ---------- Views ---------- */

  function viewToday() {
    var now = new Date();
    var key = logic.toDateKey(now);
    var hero =
      '<section class="hero"><p class="greet">' + esc(greeting(now)) + '</p>' +
      '<p class="date">' + esc(i18n.capFirst(fmt(now, LONG_DAY))) + '</p></section>';
    return (
      hero +
      weatherCardHtml() +
      card(t('today.agenda'), agendaHtml(key, false, 'today.agendaEmpty')) +
      card(t('today.habits'), habitsDueHtml(key)) +
      card(t('today.goals'), topGoalsHtml())
    );
  }

  function viewCalendar() {
    var c = state.calendar;
    var ws = i18n.weekStartsOn();
    var grid = logic.monthGrid(c.year, c.month, ws);
    var fromKey = logic.toDateKey(grid[0]);
    var toKey = logic.toDateKey(grid[41]);
    var dots = {};

    logic.occurrencesInRange(store.list('events'), fromKey, toKey).forEach(function (o) {
      dots[o.dateKey] = true;
    });
    store.list('goals').forEach(function (g) {
      if (g.deadline && g.deadline >= fromKey && g.deadline <= toKey) dots[g.deadline] = true;
    });
    store.list('milestones').forEach(function (m) {
      if (m.deadline && m.deadline >= fromKey && m.deadline <= toKey) dots[m.deadline] = true;
    });

    var today = todayKey();
    var monthTitle = i18n.capFirst(i18n.monthName(c.month, 'long') + ' ' + c.year);
    var wdNames = i18n.weekdayNames('short');

    var wdHtml = '';
    for (var k = 0; k < 7; k++) {
      wdHtml += '<span>' + esc(wdNames[(ws + k) % 7]) + '</span>';
    }

    var cells = grid
      .map(function (d) {
        var key = logic.toDateKey(d);
        var cls = ['day'];
        if (d.getMonth() !== c.month) cls.push('other-month');
        if (key === today) cls.push('today');
        if (key === c.selected) cls.push('selected');
        return (
          '<div class="day-cell"><button type="button" class="' + cls.join(' ') + '" data-action="cal-day" data-key="' + key +
          '" aria-pressed="' + (key === c.selected ? 'true' : 'false') + '" aria-label="' + esc(fmt(d, LONG_DAY)) + '">' +
          d.getDate() + (dots[key] ? '<span class="dot" aria-hidden="true"></span>' : '') + '</button></div>'
        );
      })
      .join('');

    var sel = logic.fromDateKey(c.selected) || new Date();

    return (
      '<div class="cal-head">' +
      '<button type="button" class="icon-btn" data-action="cal-prev" aria-label="' + esc(t('cal.prev')) + '">‹</button>' +
      '<h2 class="cal-title">' + esc(monthTitle) + '</h2>' +
      '<button type="button" class="icon-btn" data-action="cal-next" aria-label="' + esc(t('cal.next')) + '">›</button>' +
      '</div>' +
      '<div class="cal-toolbar">' +
      '<button type="button" class="btn btn-tonal" data-action="cal-today">' + esc(t('cal.today')) + '</button>' +
      '<button type="button" class="btn" data-action="event-add">' + esc(t('cal.addEvent')) + '</button>' +
      '</div>' +
      '<div class="cal-card">' +
      '<div class="cal-weekdays">' + wdHtml + '</div>' +
      '<div class="cal-grid">' + cells + '</div>' +
      '</div>' +
      '<section class="day-panel" aria-live="polite">' +
      '<div class="day-panel-head">' +
      '<div class="day-badge" aria-hidden="true"><span class="day-badge-num">' + sel.getDate() + '</span>' +
      '<span class="day-badge-mon">' + esc(fmt(sel, { month: 'short' }).replace('.', '')) + '</span></div>' +
      '<div class="grow"><h3 class="selected-day">' + esc(i18n.capFirst(fmt(sel, { weekday: 'long' }))) + '</h3>' +
      '<div class="muted small">' + esc(fmt(sel, { day: 'numeric', month: 'long', year: 'numeric' })) + '</div></div>' +
      '</div>' +
      agendaHtml(c.selected, true, 'cal.noItems') +
      '</section>'
    );
  }

  function viewHabits() {
    var key = todayKey();
    var today = logic.fromDateKey(key);
    var habits = habitsList();
    var logs = store.list('habitLogs');
    var head =
      '<div class="toolbar"><h2 class="toolbar-title">' + esc(t('nav.habits')) + '</h2>' +
      '<button type="button" class="btn" data-action="habit-add">' + esc(t('habits.add')) + '</button></div>';
    if (!habits.length) return head + '<p class="empty">' + esc(t('habits.empty')) + '</p>';

    var wdNames = i18n.weekdayNames('short');
    return (
      head +
      habits
        .map(function (h) {
          var streak = logic.currentStreak(h, logs, key);
          var best = logic.bestStreak(h, logs);
          var week = '';
          for (var i = 6; i >= 0; i--) {
            var d = logic.addDays(today, -i);
            var dk = logic.toDateKey(d);
            var done = isDoneOn(h.id, dk, logs);
            var due = logic.isDue(h, dk);
            week +=
              '<div class="week-col"><span class="week-label">' + esc(wdNames[d.getDay()]) + '</span>' +
              '<button type="button" class="check' + (done ? ' on' : '') + (due ? '' : ' not-due') +
              '" data-action="habit-toggle" data-id="' + esc(h.id) + '" data-key="' + dk +
              '" aria-pressed="' + (done ? 'true' : 'false') + '" aria-label="' +
              esc(t('habits.toggleDay', { date: fmt(d, LONG_DAY) })) + '">' + (done ? '✓' : '') + '</button></div>';
          }
          return (
            '<article class="card">' +
            '<div class="card-head"><span class="item-icon" aria-hidden="true">' + esc(h.icon) + '</span>' +
            '<div class="grow"><h3 class="item-title">' + esc(h.name) + '</h3>' +
            '<p class="habit-stats">' + esc(streakLabel(streak)) + ' · ' +
            esc(t('habits.best', { value: i18n.tCount('unit.day', best) })) + '</p></div>' +
            linkedBadge('habit', h.id) +
            '</div>' +
            '<div class="card-actions">' +
            '<button type="button" class="btn btn-text btn-small" data-action="habit-edit" data-id="' + esc(h.id) + '">' + esc(t('common.edit')) + '</button>' +
            '<button type="button" class="btn btn-danger btn-small" data-action="habit-delete" data-id="' + esc(h.id) + '">' + esc(t('common.delete')) + '</button>' +
            '</div>' +
            '<div class="week-row">' + week + '</div>' +
            '</article>'
          );
        })
        .join('')
    );
  }

  function goalCardHtml(x) {
    var g = x.goal;
    var deadline = g.deadline ? t('goals.deadline', { date: fmtKey(g.deadline) }) : t('goals.noDeadline');
    var modeLabel = MODE_KEY[g.mode] ? t(MODE_KEY[g.mode]) : '';

    var habitLine = '';
    if (g.mode === 'habit') {
      habitLine = x.habit
        ? '<p class="meta">' + esc((x.habit.icon ? x.habit.icon + ' ' : '') + x.habit.name) + ' · ' +
          esc(t('goals.habitProgress', { done: x.count, target: g.target || 0 })) + '</p>'
        : '<p class="meta">' + esc(t('goals.habitNone')) + '</p>';
    }

    var doneCount = x.milestones.filter(function (m) {
      return !!m.done;
    }).length;

    var msList = x.milestones.length
      ? '<ul class="list ms-list">' +
        x.milestones
          .map(function (m) {
            return (
              '<li class="item"><label><input type="checkbox" data-action="ms-toggle" data-id="' + esc(m.id) + '"' +
              (m.done ? ' checked' : '') + '><span class="item-title' + (m.done ? ' done' : '') + '">' + esc(m.title) + '</span></label>' +
              (m.deadline ? '<span class="ms-deadline">' + esc(fmtKey(m.deadline)) + '</span>' : '') +
              '<button type="button" class="btn btn-danger btn-small" data-action="ms-delete" data-id="' + esc(m.id) +
              '" aria-label="' + esc(t('common.delete') + ': ' + m.title) + '">' + esc(t('common.delete')) + '</button></li>'
            );
          })
          .join('') +
        '</ul>'
      : '<p class="empty">' + esc(t('goals.noMilestones')) + '</p>';

    var msForm =
      '<form class="ms-form" data-form="milestone" data-goal="' + esc(g.id) + '">' +
      '<input type="text" name="title" required maxlength="120" placeholder="' + esc(t('goals.milestoneTitle')) +
      '" aria-label="' + esc(t('goals.milestoneTitle')) + '">' +
      '<input type="date" name="deadline" aria-label="' + esc(t('goals.milestoneDeadline')) + '">' +
      '<button type="submit" class="btn btn-tonal btn-small">' + esc(t('common.add')) + '</button>' +
      '</form>';

    return (
      '<article class="card goal-card">' +
      '<div class="card-head"><div class="grow"><h3 class="item-title">' + esc(g.title) + '</h3>' +
      '<p class="meta">' + esc(deadline) + ' · ' + esc(modeLabel) + '</p></div>' +
      linkedBadge('goal', g.id) +
      '</div>' +
      progressHtml(x.progress) +
      habitLine +
      '<div class="card-actions">' +
      '<button type="button" class="btn btn-text btn-small" data-action="goal-edit" data-id="' + esc(g.id) + '">' + esc(t('common.edit')) + '</button>' +
      '<button type="button" class="btn btn-danger btn-small" data-action="goal-delete" data-id="' + esc(g.id) + '">' + esc(t('common.delete')) + '</button>' +
      '</div>' +
      '<h4 class="subhead">' + esc(t('goals.milestones')) + ' · ' +
      esc(t('goals.milestoneCount', { done: doneCount, total: x.milestones.length })) + '</h4>' +
      msList +
      msForm +
      '</article>'
    );
  }

  function goalSection(size, items) {
    var list = items.filter(function (x) {
      return x.goal.size === size;
    });
    var title = t(size === 'big' ? 'goals.sectionBig' : 'goals.sectionSmall');
    var body = list.length
      ? list.map(goalCardHtml).join('')
      : '<p class="empty">' + esc(t('goals.noSection')) + '</p>';
    return '<h2 class="section-title">' + esc(title) + '</h2>' + body;
  }

  function viewGoals() {
    var items = goalsWithProgress();
    var head =
      '<div class="toolbar"><h2 class="toolbar-title">' + esc(t('nav.goals')) + '</h2>' +
      '<button type="button" class="btn" data-action="goal-add">' + esc(t('goals.add')) + '</button></div>';
    if (!items.length) return head + '<p class="empty">' + esc(t('goals.empty')) + '</p>';
    return head + goalSection('big', items) + goalSection('small', items);
  }

  function viewNotes() {
    return (
      '<div class="toolbar"><h2 class="toolbar-title">' + esc(t('nav.notes')) + '</h2>' +
      '<button type="button" class="btn" data-action="note-add">' + esc(t('notes.add')) + '</button></div>' +
      '<input type="search" id="notes-search" class="search" placeholder="' + esc(t('notes.search')) +
      '" aria-label="' + esc(t('notes.search')) + '" value="' + esc(state.notesSearch) + '">' +
      '<div id="notes-results">' + notesResultsHtml() + '</div>'
    );
  }

  var VIEWS = {
    today: viewToday,
    calendar: viewCalendar,
    habits: viewHabits,
    goals: viewGoals,
    notes: viewNotes
  };

  /* ---------- Routing ---------- */

  function routeFromHash() {
    var h = (window.location.hash || '').replace('#', '');
    return ROUTES.indexOf(h) !== -1 ? h : 'today';
  }

  function onRoute() {
    var next = routeFromHash();
    var changed = next !== state.route;
    state.route = next;
    if (changed) window.scrollTo(0, 0);
    render();
    if (next === 'today') loadWeather(false);
  }

  /* ---------- Calendar actions ---------- */

  function shiftMonth(delta) {
    var c = state.calendar;
    var d = new Date(c.year, c.month + delta, 1);
    c.year = d.getFullYear();
    c.month = d.getMonth();
  }

  function selectDay(key) {
    var d = logic.fromDateKey(key);
    if (!d) return;
    state.calendar.year = d.getFullYear();
    state.calendar.month = d.getMonth();
    state.calendar.selected = key;
  }

  function initCalendar() {
    var now = new Date();
    state.calendar = { year: now.getFullYear(), month: now.getMonth(), selected: logic.toDateKey(now) };
  }

  /* ---------- Event dialog ---------- */

  function openEventDialog(eventId, defaultDate) {
    var ev = eventId ? store.get('events', eventId) : null;
    editing.eventId = ev ? ev.id : null;
    $('event-dialog-title').textContent = t(ev ? 'event.editTitle' : 'event.newTitle');
    $('event-title').value = ev ? ev.title : '';
    $('event-type').value = ev ? ev.type : 'event';
    $('event-date').value = ev ? ev.date : defaultDate || todayKey();
    $('event-time').value = ev && ev.time ? ev.time : '';
    $('event-repeat').value = ev && ev.repeat ? ev.repeat : 'none';
    $('event-notes').value = ev ? ev.notes || '' : '';
    $('event-delete').hidden = !ev;
    openDialog('event-dialog');
  }

  function saveEvent() {
    var title = $('event-title').value.trim();
    var date = $('event-date').value;
    if (!title || !logic.fromDateKey(date)) return;
    var patch = {
      title: title,
      type: $('event-type').value,
      date: date,
      time: $('event-time').value || null,
      repeat: $('event-repeat').value,
      notes: $('event-notes').value
    };
    if (editing.eventId) {
      store.update('events', editing.eventId, patch);
    } else {
      store.add('events', patch);
    }
    closeDialog('event-dialog');
  }

  function deleteEvent(id) {
    var ev = store.get('events', id);
    if (!ev) return false;
    if (!window.confirm(t('confirm.delete', { name: ev.title }))) return false;
    store.remove('events', id);
    unlinkNotes('event', id);
    return true;
  }

  /* ---------- Habit dialog ---------- */

  function openHabitDialog(habitId) {
    var h = habitId ? store.get('habits', habitId) : null;
    editing.habitId = h ? h.id : null;
    $('habit-dialog-title').textContent = t(h ? 'habits.editTitle' : 'habits.newTitle');
    $('habit-icon').value = h ? h.icon || '' : '';
    $('habit-name').value = h ? h.name : '';
    var isDays = !!(h && h.schedule && h.schedule.type === 'weekdays');
    $('habit-schedule').value = isDays ? 'weekdays' : 'daily';
    var days = isDays && Array.isArray(h.schedule.days) ? h.schedule.days.map(Number) : [];
    document.querySelectorAll('#habit-form input[name="days"]').forEach(function (cb) {
      cb.checked = days.indexOf(Number(cb.value)) !== -1;
    });
    $('habit-days-wrap').hidden = !isDays;
    $('habit-error').hidden = true;
    $('habit-delete').hidden = !h;
    openDialog('habit-dialog');
  }

  function saveHabit() {
    var name = $('habit-name').value.trim();
    if (!name) return;
    var type = $('habit-schedule').value;
    var days = Array.prototype.slice
      .call(document.querySelectorAll('#habit-form input[name="days"]:checked'))
      .map(function (cb) {
        return Number(cb.value);
      })
      .sort(function (a, b) {
        return a - b;
      });
    if (type === 'weekdays' && !days.length) {
      $('habit-error').hidden = false;
      return;
    }
    var patch = {
      name: name,
      icon: $('habit-icon').value.trim() || '✅',
      schedule: type === 'weekdays' ? { type: 'weekdays', days: days } : { type: 'daily' }
    };
    if (editing.habitId) {
      store.update('habits', editing.habitId, patch);
    } else {
      store.add('habits', patch);
    }
    closeDialog('habit-dialog');
  }

  function deleteHabit(id) {
    var h = store.get('habits', id);
    if (!h) return false;
    if (!window.confirm(t('confirm.delete', { name: h.name }))) return false;
    store.list('habitLogs').forEach(function (l) {
      if (l.habitId === id) store.remove('habitLogs', l.id);
    });
    store.list('goals').forEach(function (g) {
      if (g.habitId === id) store.update('goals', g.id, { habitId: null });
    });
    store.remove('habits', id);
    unlinkNotes('habit', id);
    return true;
  }

  /* ---------- Goal dialog ---------- */

  function option(value, label) {
    var o = document.createElement('option');
    o.value = value;
    o.textContent = label;
    return o;
  }

  function fillHabitOptions(selectedId) {
    var sel = $('goal-habit');
    sel.innerHTML = '';
    sel.appendChild(option('', t('goals.pickHabit')));
    store.list('habits').forEach(function (h) {
      var o = option(h.id, (h.icon ? h.icon + ' ' : '') + h.name);
      if (h.id === selectedId) o.selected = true;
      sel.appendChild(o);
    });
  }

  function syncGoalModeFields() {
    var mode = $('goal-mode').value;
    $('goal-manual-wrap').hidden = mode !== 'manual';
    $('goal-habit-wrap').hidden = mode !== 'habit';
  }

  function openGoalDialog(goalId) {
    var g = goalId ? store.get('goals', goalId) : null;
    editing.goalId = g ? g.id : null;
    $('goal-dialog-title').textContent = t(g ? 'goals.editTitle' : 'goals.newTitle');
    $('goal-title').value = g ? g.title : '';
    $('goal-size').value = g && g.size === 'small' ? 'small' : 'big';
    $('goal-deadline').value = g && g.deadline ? g.deadline : '';
    $('goal-mode').value = g && g.mode ? g.mode : 'manual';
    var manual = g && g.manualProgress != null ? Math.round(Number(g.manualProgress) || 0) : 0;
    $('goal-manual').value = String(manual);
    setRangeFill($('goal-manual'));
    $('goal-manual-out').textContent = manual + '%';
    fillHabitOptions(g && g.habitId ? g.habitId : '');
    $('goal-target').value = g && g.target ? String(g.target) : '10';
    $('goal-error').hidden = true;
    $('goal-delete').hidden = !g;
    syncGoalModeFields();
    openDialog('goal-dialog');
  }

  function saveGoal() {
    var title = $('goal-title').value.trim();
    if (!title) return;
    var mode = $('goal-mode').value;
    var habitId = $('goal-habit').value || null;
    var err = $('goal-error');
    if (mode === 'habit' && !habitId) {
      err.textContent = t('goals.habitRequired');
      err.hidden = false;
      return;
    }
    var target = Math.max(1, Math.round(Number($('goal-target').value) || 1));
    var patch = {
      title: title,
      size: $('goal-size').value === 'small' ? 'small' : 'big',
      deadline: $('goal-deadline').value || null,
      mode: mode,
      manualProgress: Number($('goal-manual').value) || 0,
      habitId: mode === 'habit' ? habitId : null,
      target: mode === 'habit' ? target : null
    };
    if (editing.goalId) {
      store.update('goals', editing.goalId, patch);
    } else {
      store.add('goals', patch);
    }
    closeDialog('goal-dialog');
  }

  function deleteGoal(id) {
    var g = store.get('goals', id);
    if (!g) return false;
    if (!window.confirm(t('confirm.delete', { name: g.title }))) return false;
    store.list('milestones').forEach(function (m) {
      if (m.goalId === id) store.remove('milestones', m.id);
    });
    store.remove('goals', id);
    unlinkNotes('goal', id);
    return true;
  }

  function toggleMilestone(id) {
    var m = store.get('milestones', id);
    if (m) store.update('milestones', id, { done: !m.done });
  }

  function deleteMilestone(id) {
    var m = store.get('milestones', id);
    if (m && window.confirm(t('confirm.delete', { name: m.title }))) {
      store.remove('milestones', id);
    }
  }

  function addMilestone(form) {
    var goalId = form.getAttribute('data-goal');
    var title = (form.elements.title.value || '').trim();
    if (!title || !store.get('goals', goalId)) return;
    delete msDrafts[goalId];
    store.add('milestones', {
      goalId: goalId,
      title: title,
      done: false,
      deadline: form.elements.deadline.value || null
    });
  }

  /* ---------- Note dialog (full editor) ---------- */

  function fillLinkTargets(type, selectedId) {
    var sel = $('note-link-target');
    sel.innerHTML = '';
    sel.appendChild(option('', t('common.none')));
    var items = [];
    if (type === 'event') items = store.list('events');
    else if (type === 'habit') items = store.list('habits');
    else if (type === 'goal') items = store.list('goals');
    items.forEach(function (it) {
      var o = option(it.id, it.title || it.name || '');
      if (it.id === selectedId) o.selected = true;
      sel.appendChild(o);
    });
    sel.disabled = !type;
  }

  function openNoteDialog(noteId) {
    var n = noteId ? store.get('notes', noteId) : null;
    editing.noteId = n ? n.id : null;
    $('note-dialog-title').textContent = t(n ? 'notes.editTitle' : 'notes.newTitle');
    $('note-title').value = n ? n.title || '' : '';
    $('note-body').value = n ? n.body || '' : '';
    var type = n && n.linkedType ? n.linkedType : '';
    $('note-link-type').value = type;
    fillLinkTargets(type, n ? n.linkedId : null);
    $('note-delete').hidden = !n;
    openDialog('note-dialog');
  }

  function saveNote() {
    var body = $('note-body').value;
    if (!body.trim()) return;
    var type = $('note-link-type').value || null;
    var linkId = type ? $('note-link-target').value || null : null;
    var patch = {
      title: $('note-title').value.trim(),
      body: body,
      linkedType: linkId ? type : null,
      linkedId: linkId
    };
    if (editing.noteId) {
      store.update('notes', editing.noteId, patch);
    } else {
      store.add('notes', patch);
    }
    closeDialog('note-dialog');
  }

  function deleteNote(id) {
    var n = store.get('notes', id);
    if (!n) return false;
    var name = n.title || firstLine(n.body) || t('common.untitled');
    if (!window.confirm(t('confirm.delete', { name: name }))) return false;
    store.remove('notes', id);
    return true;
  }

  /* ---------- Quick note (bottom sheet, autosave) ---------- */

  function setQuickStatus(key) {
    $('quick-status').textContent = t(key);
  }

  function openQuick() {
    if (quick.timer) clearTimeout(quick.timer);
    quick.timer = null;
    quick.id = null;
    $('quick-text').value = '';
    setQuickStatus('quick.idle');
    openDialog('quick-dialog');
    $('quick-text').focus();
  }

  function saveQuick() {
    var text = $('quick-text').value;
    if (!quick.id) {
      if (!text.trim()) {
        setQuickStatus('quick.idle');
        return;
      }
      quick.id = store.add('notes', { title: '', body: text, linkedType: null, linkedId: null }).id;
    } else {
      store.update('notes', quick.id, { body: text });
    }
    setQuickStatus('quick.saved');
  }

  function onQuickInput() {
    setQuickStatus('quick.saving');
    if (quick.timer) clearTimeout(quick.timer);
    quick.timer = setTimeout(function () {
      quick.timer = null;
      saveQuick();
    }, 400);
  }

  function finishQuick() {
    if (quick.timer) {
      clearTimeout(quick.timer);
      quick.timer = null;
      saveQuick();
    }
    if (quick.id) {
      var n = store.get('notes', quick.id);
      if (n && !String(n.body || '').trim()) {
        store.remove('notes', quick.id);
      }
    }
    quick.id = null;
  }

  /* ---------- Event delegation ---------- */

  function onClick(e) {
    var target = e.target;
    if (!target || !target.closest) return;
    if (target.tagName === 'DIALOG') {
      requestClose(target.id);
      return;
    }
    var el = target.closest('[data-action],[data-route]');
    if (!el) return;
    if (el.hasAttribute('data-route')) {
      window.location.hash = el.getAttribute('data-route');
      return;
    }

    var action = el.getAttribute('data-action');
    var id = el.getAttribute('data-id');

    switch (action) {
      case 'toggle-lang':
        i18n.setLang(i18n.getLang() === 'en' ? 'ru' : 'en');
        break;
      case 'quick-note':
        openQuick();
        break;
      case 'quick-done':
        closeDialog('quick-dialog');
        break;
      case 'close-dialog':
        requestClose(el.getAttribute('data-dialog'));
        break;
      case 'cal-prev':
        shiftMonth(-1);
        render();
        break;
      case 'cal-next':
        shiftMonth(1);
        render();
        break;
      case 'cal-today':
        initCalendar();
        render();
        break;
      case 'cal-day':
        selectDay(el.getAttribute('data-key'));
        render();
        break;
      case 'event-add':
        openEventDialog(null, state.calendar.selected);
        break;
      case 'event-edit':
        openEventDialog(id);
        break;
      case 'event-delete':
        deleteEvent(id);
        break;
      case 'event-delete-current':
        if (editing.eventId && deleteEvent(editing.eventId)) closeDialog('event-dialog');
        break;
      case 'habit-add':
        openHabitDialog(null);
        break;
      case 'habit-edit':
        openHabitDialog(id);
        break;
      case 'habit-delete':
        deleteHabit(id);
        break;
      case 'habit-delete-current':
        if (editing.habitId && deleteHabit(editing.habitId)) closeDialog('habit-dialog');
        break;
      case 'habit-toggle':
        toggleHabitDay(id, el.getAttribute('data-key'));
        break;
      case 'goal-add':
        openGoalDialog(null);
        break;
      case 'goal-edit':
        openGoalDialog(id);
        break;
      case 'goal-delete':
        deleteGoal(id);
        break;
      case 'goal-delete-current':
        if (editing.goalId && deleteGoal(editing.goalId)) closeDialog('goal-dialog');
        break;
      case 'ms-toggle':
        toggleMilestone(id);
        break;
      case 'ms-delete':
        deleteMilestone(id);
        break;
      case 'note-add':
        openNoteDialog(null);
        break;
      case 'note-edit':
        openNoteDialog(id);
        break;
      case 'note-delete-current':
        if (editing.noteId && deleteNote(editing.noteId)) closeDialog('note-dialog');
        break;
      case 'weather-retry':
        loadWeather(true);
        break;
      default:
        break;
    }
  }

  function onChange(e) {
    var el = e.target;
    var id = el.id;
    if (rememberMilestoneDraft(el)) return;
    if (id === 'event-type') {
      if (el.value === 'birthday' && !editing.eventId) $('event-repeat').value = 'yearly';
    } else if (id === 'habit-schedule') {
      $('habit-days-wrap').hidden = el.value !== 'weekdays';
    } else if (id === 'goal-mode') {
      syncGoalModeFields();
    } else if (id === 'note-link-type') {
      fillLinkTargets(el.value, null);
    }
  }

  function onInput(e) {
    var el = e.target;
    var id = el.id;
    if (rememberMilestoneDraft(el)) return;
    if (id === 'goal-manual') {
      setRangeFill(el);
      $('goal-manual-out').textContent = el.value + '%';
    } else if (id === 'quick-text') {
      onQuickInput();
    } else if (id === 'notes-search') {
      state.notesSearch = el.value;
      var box = $('notes-results');
      if (box) box.innerHTML = notesResultsHtml();
    }
  }

  function onSubmit(e) {
    var form = e.target;
    e.preventDefault();
    blurActive();
    if (form.id === 'event-form') saveEvent();
    else if (form.id === 'habit-form') saveHabit();
    else if (form.id === 'goal-form') saveGoal();
    else if (form.id === 'note-form') saveNote();
    else if (form.getAttribute('data-form') === 'milestone') addMilestone(form);
  }

  /* ---------- Init ---------- */

  function init() {
    initCalendar();
    applyStatic();
    if (D.select) D.select.init();

    i18n.onChange(function () {
      applyStatic();
      render();
    });
    store.subscribe(scheduleRender);

    document.addEventListener('click', onClick);
    document.addEventListener('submit', onSubmit);
    document.addEventListener('change', onChange);
    document.addEventListener('input', onInput);
    document.addEventListener(
      'focusout',
      function () {
        setTimeout(flushPending, 0);
      },
      true
    );

    ['quick-dialog', 'event-dialog', 'habit-dialog', 'goal-dialog', 'note-dialog'].forEach(function (id) {
      var d = $(id);
      if (d) {
        d.addEventListener('close', function () {
          onDialogClosed(id);
        });
      }
    });

    // Escape: ask before discarding unsaved form input.
    GUARDED.forEach(function (id) {
      var d = $(id);
      if (d) {
        d.addEventListener('cancel', function (e) {
          if (!confirmDiscard(id)) e.preventDefault();
        });
      }
    });

    window.addEventListener('hashchange', onRoute);

    state.route = routeFromHash();
    render();
    if (state.route === 'today') loadWeather(false);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  D.app = {
    render: render,
    routeFromHash: routeFromHash,
    state: state
  };
})();
