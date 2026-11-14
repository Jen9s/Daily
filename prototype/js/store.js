/* Local persistence (localStorage key 'daily.v1') with an in-memory fallback.
 * Soft delete, UUID ids, UTC timestamps (sync-ready). Exposes window.Daily.store.
 * Depends on Daily.i18n and Daily.logic (used only for seed data). */
(function () {
  'use strict';

  var root = (window.Daily = window.Daily || {});
  var KEY = 'daily.v1';
  var COLLECTIONS = ['events', 'habits', 'habitLogs', 'goals', 'milestones', 'notes', 'weatherCache'];

  var data = null;
  var persistent = true;
  var listeners = [];

  function nowIso() {
    return new Date().toISOString();
  }

  function newId() {
    try {
      if (window.crypto && typeof window.crypto.randomUUID === 'function') {
        return window.crypto.randomUUID();
      }
    } catch (e) {
      /* fall through to the fallback below */
    }
    return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, function (c) {
      var r = (Math.random() * 16) | 0;
      var v = c === 'x' ? r : (r & 0x3) | 0x8;
      return v.toString(16);
    });
  }

  function emptyData() {
    var d = { version: 1 };
    COLLECTIONS.forEach(function (c) {
      d[c] = [];
    });
    return d;
  }

  function load() {
    var raw = null;
    try {
      raw = window.localStorage.getItem(KEY);
    } catch (e) {
      persistent = false;
      raw = null;
    }
    if (raw) {
      try {
        var parsed = JSON.parse(raw);
        if (parsed && typeof parsed === 'object') {
          var d = emptyData();
          COLLECTIONS.forEach(function (c) {
            if (Array.isArray(parsed[c])) d[c] = parsed[c];
          });
          return { data: d, fresh: false };
        }
      } catch (e) {
        /* handled below */
      }
      backupCorrupt(raw);
    }
    return { data: emptyData(), fresh: true };
  }

  /* Keep unreadable data instead of silently overwriting it. */
  function backupCorrupt(raw) {
    var backupKey = KEY + '.corrupt-' + Date.now();
    try {
      window.localStorage.setItem(backupKey, raw);
    } catch (e) {
      /* storage unavailable or full: nothing more to do */
    }
    if (window.console) console.warn('Daily: stored data was unreadable; copied to ' + backupKey + ' and starting fresh.');
  }

  function persist() {
    if (!persistent) return;
    try {
      window.localStorage.setItem(KEY, JSON.stringify(data));
    } catch (e) {
      persistent = false; // keep working in memory
    }
  }

  function notify() {
    listeners.slice().forEach(function (fn) {
      try {
        fn();
      } catch (e) {
        if (window.console) console.error(e);
      }
    });
  }

  function col(name) {
    if (COLLECTIONS.indexOf(name) === -1) {
      throw new Error('Unknown collection: ' + name);
    }
    return data[name];
  }

  function copy(o) {
    return Object.assign({}, o);
  }

  function findRaw(name, id) {
    return col(name).find(function (x) {
      return x.id === id;
    });
  }

  /* Non-deleted items, as shallow copies, in insertion order. */
  function list(name) {
    return col(name)
      .filter(function (x) {
        return !x.deletedAt;
      })
      .map(copy);
  }

  function get(name, id) {
    var x = findRaw(name, id);
    return x && !x.deletedAt ? copy(x) : null;
  }

  function add(name, obj) {
    var t = nowIso();
    var src = obj || {};
    var item = Object.assign({}, src, {
      id: src.id || newId(),
      createdAt: t,
      updatedAt: t,
      deletedAt: null
    });
    col(name).push(item);
    persist();
    notify();
    return copy(item);
  }

  function update(name, id, patch) {
    var item = findRaw(name, id);
    if (!item || item.deletedAt) return null;
    var p = patch || {};
    Object.keys(p).forEach(function (k) {
      if (k !== 'id' && k !== 'createdAt' && k !== 'deletedAt') {
        item[k] = p[k];
      }
    });
    item.updatedAt = nowIso();
    persist();
    notify();
    return copy(item);
  }

  /* Soft delete. Returns true if something was removed. */
  function remove(name, id) {
    var item = findRaw(name, id);
    if (!item || item.deletedAt) return false;
    var t = nowIso();
    item.deletedAt = t;
    item.updatedAt = t;
    persist();
    notify();
    return true;
  }

  function subscribe(fn) {
    listeners.push(fn);
    return function unsubscribe() {
      listeners = listeners.filter(function (f) {
        return f !== fn;
      });
    };
  }

  /* First run only: sample data in the current language. */
  function seed() {
    var t = root.i18n.t;
    var logic = root.logic;
    var today = new Date();

    add('events', {
      title: t('seed.classTitle'),
      type: 'class',
      date: logic.toDateKey(logic.addDays(today, -14)),
      time: '18:30',
      repeat: 'weekly',
      notes: ''
    });

    var bday = logic.addDays(today, 3);
    add('events', {
      title: t('seed.birthdayTitle'),
      type: 'birthday',
      date: '1980' + logic.toDateKey(bday).slice(4),
      time: null,
      repeat: 'yearly',
      notes: ''
    });

    var readHabit = add('habits', {
      name: t('seed.readHabit'),
      icon: '📖',
      schedule: { type: 'daily' }
    });
    var runHabit = add('habits', {
      name: t('seed.runHabit'),
      icon: '🏃',
      schedule: { type: 'weekdays', days: [1, 3, 5] }
    });

    var i;
    for (i = 1; i <= 3; i++) {
      add('habitLogs', { habitId: readHabit.id, dateKey: logic.toDateKey(logic.addDays(today, -i)) });
    }
    for (i = 1; i <= 10; i++) {
      var past = logic.addDays(today, -i);
      if (logic.isDue(runHabit, logic.toDateKey(past))) {
        add('habitLogs', { habitId: runHabit.id, dateKey: logic.toDateKey(past) });
      }
    }

    var bigGoal = add('goals', {
      title: t('seed.bigGoal'),
      size: 'big',
      deadline: logic.toDateKey(logic.addDays(today, 60)),
      mode: 'milestones',
      manualProgress: 0,
      habitId: null,
      target: null
    });
    add('milestones', { goalId: bigGoal.id, title: t('seed.ms1'), done: true, deadline: null });
    add('milestones', { goalId: bigGoal.id, title: t('seed.ms2'), done: false, deadline: null });
    add('milestones', {
      goalId: bigGoal.id,
      title: t('seed.ms3'),
      done: false,
      deadline: logic.toDateKey(logic.addDays(today, 7))
    });

    add('goals', {
      title: t('seed.smallGoal'),
      size: 'small',
      deadline: null,
      mode: 'habit',
      manualProgress: 0,
      habitId: runHabit.id,
      target: 20
    });

    add('notes', { title: '', body: t('seed.note'), linkedType: null, linkedId: null });
  }

  var loaded = load();
  data = loaded.data;
  if (loaded.fresh) {
    seed();
  }

  root.store = {
    collections: COLLECTIONS.slice(),
    list: list,
    get: get,
    add: add,
    update: update,
    remove: remove,
    subscribe: subscribe,
    isPersistent: function () {
      return persistent;
    }
  };
})();
