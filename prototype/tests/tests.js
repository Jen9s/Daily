/* Tiny test runner and test suite for the Daily web prototype.
 * Plain script, no libraries. Loaded by tests.html after ../js/i18n.js, logic.js, store.js, weather.js (not app.js).
 * Results go into <pre id="results"> and document.title becomes "PASS x/y" or "FAIL x/y". */
(function () {
  'use strict';

  var D = window.Daily;
  var tests = [];
  var records = [];

  function test(group, name, fn) {
    tests.push({ group: group, name: name, fn: fn });
  }

  /* ---------- Assertions ---------- */

  function show(v) {
    if (v === undefined) return 'undefined';
    if (typeof v === 'number' && isNaN(v)) return 'NaN';
    if (typeof v === 'function') return 'function';
    if (v instanceof Date) return isNaN(v.getTime()) ? 'Invalid Date' : 'Date ' + v.toISOString();
    try {
      var s = JSON.stringify(v);
      return s === undefined ? String(v) : s;
    } catch (e) {
      return String(v);
    }
  }

  function same(a, b) {
    if (a === b) return true;
    if (typeof a === 'number' && typeof b === 'number') return isNaN(a) && isNaN(b);
    if (a instanceof Date && b instanceof Date) return a.getTime() === b.getTime();
    if (!a || !b || typeof a !== 'object' || typeof b !== 'object') return false;
    if (Array.isArray(a) !== Array.isArray(b)) return false;
    var ka = Object.keys(a).sort();
    var kb = Object.keys(b).sort();
    if (ka.length !== kb.length) return false;
    for (var i = 0; i < ka.length; i++) {
      if (ka[i] !== kb[i] || !same(a[ka[i]], b[kb[i]])) return false;
    }
    return true;
  }

  function fail(msg, expected, actual) {
    throw { __assert: true, msg: msg, expected: show(expected), actual: show(actual) };
  }

  function eq(actual, expected, msg) {
    if (!same(actual, expected)) fail(msg, expected, actual);
  }

  function ok(cond, msg) {
    if (!cond) fail(msg, 'condition to hold', 'condition is false');
  }

  function throwsError(fn, msg) {
    var threw = false;
    try {
      fn();
    } catch (e) {
      threw = true;
    }
    if (!threw) fail(msg, 'an exception', 'no exception');
  }

  /* ---------- Helpers ---------- */

  // Runs fn with the UI language set to lang, then restores the previous language.
  function withLang(lang, fn) {
    var prev = D.i18n.getLang();
    D.i18n.setLang(lang);
    try {
      return fn();
    } finally {
      D.i18n.setLang(prev);
    }
  }

  // Busy-wait so that two ISO timestamps taken in a row differ (millisecond resolution).
  function waitMs(ms) {
    var t0 = Date.now();
    while (Date.now() - t0 < ms) { /* spin */ }
  }

  var evCounter = 0;
  function ev(o) {
    evCounter += 1;
    return Object.assign({
      id: 'ev' + evCounter,
      title: 'Event ' + evCounter,
      type: 'event',
      date: '2024-01-01',
      time: null,
      repeat: 'none',
      notes: '',
      deletedAt: null
    }, o);
  }

  function occKeys(events, from, to) {
    return D.logic.occurrencesInRange(events, from, to).map(function (o) {
      return o.dateKey;
    });
  }

  function habit(schedule) {
    return { id: 'h1', name: 'Read', icon: '📖', schedule: schedule || { type: 'daily' }, deletedAt: null };
  }

  function logsFor(habitId, keys) {
    return keys.map(function (k, i) {
      return { id: habitId + '-log-' + i + '-' + k, habitId: habitId, dateKey: k, deletedAt: null };
    });
  }

  function goal(o) {
    return Object.assign({
      id: 'g1',
      title: 'Goal',
      size: 'big',
      mode: 'manual',
      manualProgress: 0,
      habitId: null,
      target: null,
      deadline: null,
      deletedAt: null
    }, o);
  }

  function milestone(goalId, done, extra) {
    return Object.assign({ id: 'm' + Math.random().toString(36).slice(2), goalId: goalId, title: 'Step', done: done, deadline: null, deletedAt: null }, extra || {});
  }

  function placeholders(s) {
    return (String(s).match(/\{\w+\}/g) || []).slice().sort().join(' ');
  }

  /* ================= dates ================= */

  var L = function () { return D.logic; };

  test('dates', 'toDateKey uses local calendar fields and zero-pads', function () {
    eq(L().toDateKey(new Date(2024, 0, 5, 12)), '2024-01-05', 'single-digit month and day');
    eq(L().toDateKey(new Date(2024, 10, 14, 9)), '2024-11-14', 'two-digit month and day');
  });

  test('dates', 'toDateKey keeps the same day at local midnight and 23:59:59', function () {
    eq(L().toDateKey(new Date(2024, 2, 10, 0, 0, 0)), '2024-03-10', 'midnight');
    eq(L().toDateKey(new Date(2024, 2, 10, 23, 59, 59)), '2024-03-10', 'last second of the day');
  });

  test('dates', 'toDateKey handles year boundary', function () {
    eq(L().toDateKey(new Date(2024, 11, 31, 23, 59)), '2024-12-31', 'last minute of the year');
    eq(L().toDateKey(new Date(2025, 0, 1, 0, 0)), '2025-01-01', 'first minute of the new year');
  });

  test('dates', 'fromDateKey returns a local midnight Date for a valid key', function () {
    var d = L().fromDateKey('2024-07-09');
    ok(d instanceof Date, 'returns a Date');
    eq([d.getFullYear(), d.getMonth(), d.getDate(), d.getHours()], [2024, 6, 9, 0], 'local y/m/d and hour 0');
  });

  test('dates', 'fromDateKey rejects impossible and malformed keys', function () {
    var bad = ['2023-02-29', '2024-04-31', '2024-13-01', '2024-00-10', '2024-1-05', '2024-01-05T00:00', '', 'abc', null, undefined, 20240105];
    bad.forEach(function (k) {
      eq(L().fromDateKey(k), null, 'fromDateKey(' + show(k) + ') must be null');
    });
  });

  test('dates', 'fromDateKey accepts leap day 2024-02-29', function () {
    var d = L().fromDateKey('2024-02-29');
    ok(d !== null, 'valid leap day');
    eq(d.getDate(), 29, 'day of month');
  });

  test('dates', 'toDateKey(fromDateKey(k)) round-trips', function () {
    ['2024-02-29', '2023-12-31', '2025-01-01', '1999-09-09'].forEach(function (k) {
      eq(L().toDateKey(L().fromDateKey(k)), k, 'round trip ' + k);
    });
  });

  test('dates', 'addDays crosses month, year and leap-day boundaries', function () {
    eq(L().toDateKey(L().addDays('2024-01-31', 1)), '2024-02-01', 'Jan 31 + 1');
    eq(L().toDateKey(L().addDays('2024-12-31', 1)), '2025-01-01', 'Dec 31 + 1');
    eq(L().toDateKey(L().addDays('2024-03-01', -1)), '2024-02-29', 'Mar 1 - 1 in leap year');
    eq(L().toDateKey(L().addDays('2023-03-01', -1)), '2023-02-28', 'Mar 1 - 1 in common year');
    eq(L().toDateKey(L().addDays('2024-05-10', 0)), '2024-05-10', 'adding 0 days');
  });

  test('dates', 'addDays accepts a Date and does not mutate it', function () {
    var d = new Date(2024, 0, 31, 15, 30);
    var r = L().addDays(d, 1);
    eq(L().toDateKey(d), '2024-01-31', 'input unchanged');
    eq(L().toDateKey(r), '2024-02-01', 'result is next day');
    eq(r.getHours(), 0, 'result is local midnight');
  });

  test('dates', 'daysInMonth handles leap years and month lengths', function () {
    var cases = [[2024, 1, 29], [2023, 1, 28], [2000, 1, 29], [1900, 1, 28], [2024, 0, 31], [2024, 3, 30], [2024, 11, 31]];
    cases.forEach(function (c) {
      eq(L().daysInMonth(c[0], c[1]), c[2], 'daysInMonth(' + c[0] + ', ' + c[1] + ')');
    });
  });

  test('dates', 'isLeap follows the Gregorian rules', function () {
    var cases = [[2000, true], [1900, false], [2024, true], [2023, false], [2100, false], [2400, true]];
    cases.forEach(function (c) {
      eq(L().isLeap(c[0]), c[1], 'isLeap(' + c[0] + ')');
    });
  });

  test('dates', 'dayDiff counts calendar days, including across DST changes', function () {
    eq(L().dayDiff('2024-01-01', '2024-03-01'), 60, 'leap year Jan 1 to Mar 1');
    eq(L().dayDiff('2024-03-01', '2024-01-01'), -60, 'negative when b is earlier');
    eq(L().dayDiff('2024-05-10', '2024-05-10'), 0, 'same day');
    eq(L().dayDiff('2024-03-09', '2024-03-11'), 2, 'across US DST start (Mar 10)');
    eq(L().dayDiff('2024-10-27', '2024-10-29'), 2, 'across EU DST end (Oct 27)');
    eq(L().dayDiff(new Date(2024, 0, 1, 23, 59), new Date(2024, 0, 2, 0, 1)), 1, 'times of day are ignored');
  });

  test('dates', 'startOfWeek honours weekStartsOn (0 = Sunday, 1 = Monday)', function () {
    eq(L().toDateKey(L().startOfWeek('2024-01-03', 0)), '2023-12-31', 'Wed, Sunday start');
    eq(L().toDateKey(L().startOfWeek('2024-01-03', 1)), '2024-01-01', 'Wed, Monday start');
    eq(L().toDateKey(L().startOfWeek('2024-01-07', 0)), '2024-01-07', 'Sunday itself, Sunday start');
    eq(L().toDateKey(L().startOfWeek('2024-01-07', 1)), '2024-01-01', 'Sunday, Monday start');
    eq(L().toDateKey(L().startOfWeek('2024-01-01', 1)), '2024-01-01', 'Monday itself, Monday start');
    eq(L().toDateKey(L().startOfWeek('2024-01-06', 0)), '2023-12-31', 'Saturday, Sunday start');
  });

  test('dates', 'monthGrid is 42 consecutive days starting on the chosen weekday', function () {
    var cases = [[2024, 0, 0], [2024, 0, 1], [2024, 1, 0], [2026, 1, 1], [2021, 1, 1], [2024, 8, 0], [2025, 11, 1]];
    cases.forEach(function (c) {
      var g = L().monthGrid(c[0], c[1], c[2]);
      var tag = 'monthGrid(' + c.join(', ') + ')';
      eq(g.length, 42, tag + ' length');
      eq(g[0].getDay(), c[2], tag + ' first cell weekday');
      for (var i = 1; i < 42; i++) {
        eq(L().toDateKey(g[i]), L().toDateKey(L().addDays(g[i - 1], 1)), tag + ' consecutive at index ' + i);
      }
    });
  });

  test('dates', 'monthGrid specific first and last cells', function () {
    var a = L().monthGrid(2024, 0, 0);
    eq(L().toDateKey(a[0]), '2023-12-31', 'Jan 2024, Sunday start: first cell');
    eq(L().toDateKey(a[41]), '2024-02-10', 'Jan 2024, Sunday start: last cell');
    eq(L().toDateKey(L().monthGrid(2024, 0, 1)[0]), '2024-01-01', 'Jan 2024, Monday start: first cell');
    eq(L().toDateKey(L().monthGrid(2024, 1, 0)[0]), '2024-01-28', 'Feb 2024, Sunday start: first cell');
    eq(L().toDateKey(L().monthGrid(2026, 1, 1)[0]), '2026-01-26', 'Feb 2026 (starts Sunday), Monday start: first cell');
  });

  test('dates', 'monthGrid contains every day of the month exactly once', function () {
    [[2023, 1, 28], [2024, 1, 29], [2024, 0, 31], [2024, 3, 30]].forEach(function (c) {
      var g = L().monthGrid(c[0], c[1], 1);
      var prefix = c[0] + '-' + (c[1] < 9 ? '0' : '') + (c[1] + 1) + '-';
      var inMonth = g.filter(function (d) {
        return L().toDateKey(d).indexOf(prefix) === 0;
      });
      eq(inMonth.length, c[2], 'days of month ' + prefix + '*');
    });
  });

  /* ================= recurrence ================= */

  test('recurrence', 'repeat none appears once, inside the range only', function () {
    var e = ev({ date: '2024-05-10' });
    eq(occKeys([e], '2024-05-01', '2024-05-31'), ['2024-05-10'], 'inside range');
    eq(occKeys([e], '2024-06-01', '2024-06-30'), [], 'range after the event');
    eq(occKeys([e], '2024-04-01', '2024-05-09'), [], 'range ends before the event');
  });

  test('recurrence', 'daily repeats every day', function () {
    var e = ev({ date: '2024-01-30', repeat: 'daily' });
    eq(occKeys([e], '2024-02-01', '2024-02-03'), ['2024-02-01', '2024-02-02', '2024-02-03'], 'three days across month end');
  });

  test('recurrence', 'recurrence never produces dates before the start date', function () {
    var daily = ev({ date: '2024-02-02', repeat: 'daily' });
    eq(occKeys([daily], '2024-01-30', '2024-02-03'), ['2024-02-02', '2024-02-03'], 'daily starting Feb 2');
    var weekly = ev({ date: '2024-01-03', repeat: 'weekly' });
    eq(occKeys([weekly], '2023-12-25', '2024-01-09'), ['2024-01-03'], 'weekly starting Jan 3, range starts earlier');
    var monthly = ev({ date: '2024-03-15', repeat: 'monthly' });
    eq(occKeys([monthly], '2024-01-01', '2024-04-30'), ['2024-03-15', '2024-04-15'], 'monthly starting Mar 15');
    var yearly = ev({ date: '2024-05-10', repeat: 'yearly' });
    eq(occKeys([yearly], '2023-01-01', '2024-12-31'), ['2024-05-10'], 'yearly starting 2024');
  });

  test('recurrence', 'weekly repeats on the same weekday', function () {
    var e = ev({ date: '2024-01-03', repeat: 'weekly' });
    eq(occKeys([e], '2024-01-01', '2024-01-31'), ['2024-01-03', '2024-01-10', '2024-01-17', '2024-01-24', '2024-01-31'], 'Wednesdays in January 2024');
  });

  test('recurrence', 'weekly expansion when the range starts mid-cycle', function () {
    var e = ev({ date: '2024-01-03', repeat: 'weekly' });
    eq(occKeys([e], '2024-01-08', '2024-01-16'), ['2024-01-10'], 'only Jan 10 inside Jan 8 to 16');
  });

  test('recurrence', 'monthly keeps the day of month', function () {
    var e = ev({ date: '2024-01-15', repeat: 'monthly' });
    eq(occKeys([e], '2024-01-01', '2024-04-30'), ['2024-01-15', '2024-02-15', '2024-03-15', '2024-04-15'], 'the 15th each month');
  });

  test('recurrence', 'monthly on day 31 skips months that lack it', function () {
    var e = ev({ date: '2024-01-31', repeat: 'monthly' });
    eq(occKeys([e], '2024-01-01', '2024-05-31'), ['2024-01-31', '2024-03-31', '2024-05-31'], 'no Feb 31 or Apr 31');
  });

  test('recurrence', 'monthly on day 30 skips February', function () {
    var e = ev({ date: '2024-01-30', repeat: 'monthly' });
    eq(occKeys([e], '2024-02-01', '2024-03-31'), ['2024-03-30'], 'Feb 30 does not exist');
  });

  test('recurrence', 'monthly crosses the year boundary', function () {
    var e = ev({ date: '2024-11-20', repeat: 'monthly' });
    eq(occKeys([e], '2024-12-01', '2025-01-31'), ['2024-12-20', '2025-01-20'], 'Dec 20 and Jan 20');
  });

  test('recurrence', 'yearly repeats on the same month and day', function () {
    var e = ev({ date: '2020-05-10', repeat: 'yearly' });
    eq(occKeys([e], '2023-01-01', '2025-12-31'), ['2023-05-10', '2024-05-10', '2025-05-10'], 'May 10 each year');
  });

  test('recurrence', 'yearly on Feb 29 falls back to Feb 28 in non-leap years', function () {
    var e = ev({ date: '2024-02-29', repeat: 'yearly' });
    eq(
      occKeys([e], '2024-01-01', '2028-12-31'),
      ['2024-02-29', '2025-02-28', '2026-02-28', '2027-02-28', '2028-02-29'],
      'Feb 29 / Feb 28 pattern'
    );
  });

  test('recurrence', 'yearly with a start date in the future yields nothing in an earlier range', function () {
    var e = ev({ date: '2030-01-01', repeat: 'yearly' });
    eq(occKeys([e], '2024-01-01', '2025-12-31'), [], 'no occurrences before start');
  });

  test('recurrence', 'range boundaries are inclusive', function () {
    eq(occKeys([ev({ date: '2024-05-01' })], '2024-05-01', '2024-05-01'), ['2024-05-01'], 'single-day range on the event date');
    eq(occKeys([ev({ date: '2024-05-31' })], '2024-05-01', '2024-05-31'), ['2024-05-31'], 'event on the last day of the range');
    eq(occKeys([ev({ date: '2024-05-01', repeat: 'daily' })], '2024-05-01', '2024-05-01'), ['2024-05-01'], 'daily, single day');
  });

  test('recurrence', 'results are sorted by date, then time, with untimed items first', function () {
    var events = [
      ev({ title: 'A', date: '2024-05-02', time: '09:00' }),
      ev({ title: 'B', date: '2024-05-02', time: null }),
      ev({ title: 'C', date: '2024-05-02', time: '08:00' }),
      ev({ title: 'D', date: '2024-05-01', time: '23:00' })
    ];
    var titles = D.logic.occurrencesInRange(events, '2024-05-01', '2024-05-31').map(function (o) {
      return o.event.title;
    });
    eq(titles, ['D', 'B', 'C', 'A'], 'date first, then time, untimed before timed');
  });

  test('recurrence', 'soft-deleted events are skipped', function () {
    var e = ev({ date: '2024-05-10', repeat: 'daily', deletedAt: '2024-05-01T00:00:00.000Z' });
    eq(occKeys([e], '2024-05-01', '2024-05-31'), [], 'deleted series produces nothing');
  });

  test('recurrence', 'invalid dates and inverted ranges yield nothing', function () {
    eq(occKeys([ev({ date: '2024-02-30' })], '2024-01-01', '2024-12-31'), [], 'invalid event date');
    eq(occKeys([ev({ date: '2024-05-01' })], '2024-05-10', '2024-05-01'), [], 'from after to');
    eq(occKeys([ev({ date: '2024-05-01' })], 'nope', '2024-05-31'), [], 'invalid range key');
  });

  test('recurrence', 'an unknown repeat value behaves like repeat none', function () {
    var e = ev({ date: '2024-05-10', repeat: 'hourly' });
    eq(occKeys([e], '2024-05-01', '2024-06-30'), ['2024-05-10'], 'single occurrence');
  });

  /* ================= habits ================= */

  test('habits', 'isDue: daily is due every day', function () {
    var h = habit({ type: 'daily' });
    ok(D.logic.isDue(h, '2024-01-01'), 'Monday');
    ok(D.logic.isDue(h, '2024-01-07'), 'Sunday');
    ok(D.logic.isDue({ id: 'h9', name: 'No schedule field' }, '2024-01-02'), 'missing schedule field defaults to daily');
  });

  test('habits', 'isDue: weekdays uses 0 = Sunday', function () {
    var h = habit({ type: 'weekdays', days: [1, 3, 5] });
    ok(D.logic.isDue(h, '2024-01-01'), 'Mon 2024-01-01 is due');
    ok(!D.logic.isDue(h, '2024-01-02'), 'Tue is not due');
    ok(D.logic.isDue(h, '2024-01-05'), 'Fri 2024-01-05 is due');
    ok(!D.logic.isDue(h, '2024-01-06'), 'Sat is not due');
    ok(!D.logic.isDue(h, '2024-01-07'), 'Sun is not due');
    ok(D.logic.isDue(habit({ type: 'weekdays', days: [0] }), '2024-01-07'), 'Sunday (0) is due when selected');
    ok(!D.logic.isDue(habit({ type: 'weekdays', days: [] }), '2024-01-01'), 'empty days means never due');
    ok(!D.logic.isDue(null, '2024-01-01'), 'null habit is not due');
  });

  test('habits', 'currentStreak counts today when it is done', function () {
    var logs = logsFor('h1', ['2024-03-10', '2024-03-09', '2024-03-08', '2024-03-06']);
    eq(D.logic.currentStreak(habit(), logs, '2024-03-10'), 3, 'today, yesterday, day before; gap on Mar 7');
  });

  test('habits', 'currentStreak keeps the streak when today is not done yet', function () {
    var logs = logsFor('h1', ['2024-03-09', '2024-03-08', '2024-03-07']);
    eq(D.logic.currentStreak(habit(), logs, '2024-03-10'), 3, 'counted from yesterday');
  });

  test('habits', 'currentStreak is 0 when today and yesterday are both not done', function () {
    var logs = logsFor('h1', ['2024-03-08', '2024-03-07']);
    eq(D.logic.currentStreak(habit(), logs, '2024-03-10'), 0, 'streak broken');
    eq(D.logic.currentStreak(habit(), [], '2024-03-10'), 0, 'no logs at all');
  });

  test('habits', 'currentStreak ignores logs of other habits and soft-deleted logs', function () {
    var other = logsFor('h2', ['2024-03-10', '2024-03-09']);
    eq(D.logic.currentStreak(habit(), other, '2024-03-10'), 0, 'other habit logs do not count');
    var logs = logsFor('h1', ['2024-03-10', '2024-03-09']);
    logs[0].deletedAt = '2024-03-10T12:00:00.000Z';
    eq(D.logic.currentStreak(habit(), logs, '2024-03-10'), 1, 'deleted today-log is not done; yesterday counts');
  });

  test('habits', 'weekday streak: non-due days neither count nor break it', function () {
    var h = habit({ type: 'weekdays', days: [1, 3, 5] });
    // Fri Jan 5, Wed Jan 3, Mon Jan 1 done; Tue/Thu are not due.
    eq(D.logic.currentStreak(h, logsFor('h1', ['2024-01-05', '2024-01-03', '2024-01-01']), '2024-01-05'), 3, 'Mon, Wed, Fri streak');
  });

  test('habits', 'weekday streak: today not due does not break the streak', function () {
    var h = habit({ type: 'weekdays', days: [1, 3, 5] });
    // Today is Sat Jan 6 (not due). Fri, Wed, Mon done.
    eq(D.logic.currentStreak(h, logsFor('h1', ['2024-01-05', '2024-01-03', '2024-01-01']), '2024-01-06'), 3, 'Sat is skipped');
  });

  test('habits', 'weekday streak: a missed due day breaks the streak', function () {
    var h = habit({ type: 'weekdays', days: [1, 3, 5] });
    // Wed Jan 3 missed.
    eq(D.logic.currentStreak(h, logsFor('h1', ['2024-01-05', '2024-01-01']), '2024-01-05'), 1, 'only Friday counts');
  });

  test('habits', 'weekday streak: due but not yet done today keeps the previous streak', function () {
    var h = habit({ type: 'weekdays', days: [1, 3, 5] });
    eq(D.logic.currentStreak(h, logsFor('h1', ['2024-01-03', '2024-01-01']), '2024-01-05'), 2, 'Fri not done yet');
  });

  test('habits', 'bestStreak finds the longest run of consecutive due days', function () {
    var keys = ['2024-01-01', '2024-01-02', '2024-01-03', '2024-01-05', '2024-01-06', '2024-01-07', '2024-01-08', '2024-01-09'];
    eq(D.logic.bestStreak(habit(), logsFor('h1', keys)), 5, 'run of 5 from Jan 5 to Jan 9');
  });

  test('habits', 'bestStreak is 0 with no logs', function () {
    eq(D.logic.bestStreak(habit(), []), 0, 'no logs');
    eq(D.logic.bestStreak(habit(), logsFor('h2', ['2024-01-01'])), 0, 'only another habit logged');
  });

  test('habits', 'bestStreak on a weekday habit skips non-due days and resets on a gap', function () {
    var h = habit({ type: 'weekdays', days: [1, 3, 5] });
    // Mon 1, Wed 3, Fri 5, Mon 8 done (run 4); Wed 10 missed; Fri 12 done (run 1).
    eq(D.logic.bestStreak(h, logsFor('h1', ['2024-01-01', '2024-01-03', '2024-01-05', '2024-01-08', '2024-01-12'])), 4, 'best is 4');
    // Only non-due days logged: no run at all.
    eq(D.logic.bestStreak(h, logsFor('h1', ['2024-01-06', '2024-01-07'])), 0, 'weekend logs are not due');
  });

  test('habits', 'completionRate counts missed due days and leaves today out while it is pending', function () {
    // Window: Mar 4..Mar 10 (7 days). Done Mar 4..8 and Mar 10; Mar 9 missed.
    var logs = logsFor('h1', ['2024-03-04', '2024-03-05', '2024-03-06', '2024-03-07', '2024-03-08', '2024-03-10']);
    eq(D.logic.completionRate(habit(), logs, 7, '2024-03-10'), 86, '6 of 7 due days');
    // Today (Mar 10) not done: excluded from the denominator. 5 of 6.
    var logs2 = logsFor('h1', ['2024-03-04', '2024-03-05', '2024-03-06', '2024-03-07', '2024-03-08']);
    eq(D.logic.completionRate(habit(), logs2, 7, '2024-03-10'), 83, '5 of 6 due days, today pending');
  });

  test('habits', 'completionRate is 0 for no due days or a zero-length window', function () {
    var sundayOnly = habit({ type: 'weekdays', days: [0] });
    eq(D.logic.completionRate(sundayOnly, [], 2, '2024-01-03'), 0, 'window has no Sunday');
    eq(D.logic.completionRate(habit(), [], 0, '2024-01-03'), 0, 'zero days');
  });

  /* ================= goals ================= */

  test('goals', 'manual mode returns manualProgress', function () {
    eq(D.logic.goalProgress(goal({ mode: 'manual', manualProgress: 40 }), [], []), 40, 'plain value');
  });

  test('goals', 'manual mode clamps to 0..100', function () {
    eq(D.logic.goalProgress(goal({ manualProgress: 150 }), [], []), 100, 'above 100');
    eq(D.logic.goalProgress(goal({ manualProgress: -20 }), [], []), 0, 'below 0');
  });

  test('goals', 'manual mode tolerates missing or string values', function () {
    eq(D.logic.goalProgress(goal({ manualProgress: undefined }), [], []), 0, 'undefined');
    eq(D.logic.goalProgress(goal({ manualProgress: '35' }), [], []), 35, 'numeric string');
    eq(D.logic.goalProgress(goal({ mode: undefined, manualProgress: 25 }), [], []), 25, 'missing mode behaves as manual');
  });

  test('goals', 'milestones mode with zero milestones returns 0 (no divide by zero)', function () {
    eq(D.logic.goalProgress(goal({ mode: 'milestones' }), [], []), 0, 'no milestones');
    eq(D.logic.goalProgress(goal({ mode: 'milestones' }), undefined, []), 0, 'milestones undefined');
  });

  test('goals', 'milestones mode returns the percentage of completed milestones', function () {
    var g = goal({ id: 'g1', mode: 'milestones' });
    eq(D.logic.goalProgress(g, [milestone('g1', true), milestone('g1', false), milestone('g1', false)], []), 33, '1 of 3');
    eq(D.logic.goalProgress(g, [milestone('g1', true), milestone('g1', true), milestone('g1', false)], []), 67, '2 of 3 rounds to 67');
    eq(D.logic.goalProgress(g, [milestone('g1', true), milestone('g1', true)], []), 100, 'all done');
    eq(D.logic.goalProgress(g, [milestone('g1', false)], []), 0, 'none done');
  });

  test('goals', 'milestones mode ignores other goals and deleted milestones', function () {
    var g = goal({ id: 'g1', mode: 'milestones' });
    var ms = [
      milestone('g1', true),
      milestone('g1', false),
      milestone('g2', true),
      milestone('g2', true),
      milestone('g2', true),
      milestone('g1', true, { deletedAt: '2024-01-01T00:00:00.000Z' })
    ];
    eq(D.logic.goalProgress(g, ms, []), 50, 'only g1 live milestones: 1 of 2');
  });

  test('goals', 'habit mode counts distinct check-in days of the linked habit over the target', function () {
    var g = goal({ id: 'g1', mode: 'habit', habitId: 'h1', target: 10 });
    var logs = logsFor('h1', ['2024-01-01', '2024-01-02', '2024-01-03']);
    eq(D.logic.goalProgress(g, [], logs), 30, '3 of 10');
  });

  test('goals', 'habit mode counts a duplicate log on the same day once', function () {
    var g = goal({ id: 'g1', mode: 'habit', habitId: 'h1', target: 10 });
    var logs = logsFor('h1', ['2024-01-01', '2024-01-01', '2024-01-02']);
    eq(D.logic.goalProgress(g, [], logs), 20, '2 distinct days of 10');
  });

  test('goals', 'habit mode clamps to 100 when check-ins exceed the target', function () {
    var g = goal({ id: 'g1', mode: 'habit', habitId: 'h1', target: 10 });
    var keys = [];
    for (var i = 1; i <= 12; i++) keys.push('2024-01-' + (i < 10 ? '0' : '') + i);
    eq(D.logic.goalProgress(g, [], logsFor('h1', keys)), 100, '12 of 10 clamps to 100');
  });

  test('goals', 'habit mode ignores other habits and deleted logs', function () {
    var g = goal({ id: 'g1', mode: 'habit', habitId: 'h1', target: 4 });
    var logs = logsFor('h1', ['2024-01-01', '2024-01-02']).concat(logsFor('h2', ['2024-01-03', '2024-01-04', '2024-01-05', '2024-01-06', '2024-01-07']));
    logs.push({ id: 'x', habitId: 'h1', dateKey: '2024-01-09', deletedAt: '2024-01-10T00:00:00.000Z' });
    eq(D.logic.goalProgress(g, [], logs), 50, '2 of 4');
  });

  test('goals', 'habit mode returns 0 with no linked habit, zero target, or no logs', function () {
    eq(D.logic.goalProgress(goal({ mode: 'habit', habitId: null, target: 10 }), [], logsFor('h1', ['2024-01-01'])), 0, 'no habitId');
    eq(D.logic.goalProgress(goal({ mode: 'habit', habitId: 'h1', target: 0 }), [], logsFor('h1', ['2024-01-01'])), 0, 'target 0 (no divide by zero)');
    eq(D.logic.goalProgress(goal({ mode: 'habit', habitId: 'h1', target: null }), [], logsFor('h1', ['2024-01-01'])), 0, 'target null');
    eq(D.logic.goalProgress(goal({ mode: 'habit', habitId: 'h1', target: 5 }), [], []), 0, 'no logs');
  });

  test('goals', 'goalProgress returns an integer and a missing goal gives 0', function () {
    var v = D.logic.goalProgress(goal({ mode: 'habit', habitId: 'h1', target: 3 }), [], logsFor('h1', ['2024-01-01']));
    eq(Number.isInteger(v), true, 'integer result');
    eq(v, 33, '1 of 3 rounds to 33');
    eq(D.logic.goalProgress(null, [], []), 0, 'null goal');
  });

  /* ================= i18n ================= */

  test('i18n', 'en and ru define exactly the same keys', function () {
    var en = Object.keys(D.i18n.dictionaries.en);
    var ru = Object.keys(D.i18n.dictionaries.ru);
    var missingInRu = en.filter(function (k) { return ru.indexOf(k) === -1; });
    var missingInEn = ru.filter(function (k) { return en.indexOf(k) === -1; });
    eq(missingInRu, [], 'keys present in en but missing in ru');
    eq(missingInEn, [], 'keys present in ru but missing in en');
  });

  test('i18n', 'every translation is a non-empty string', function () {
    ['en', 'ru'].forEach(function (lang) {
      var d = D.i18n.dictionaries[lang];
      var bad = Object.keys(d).filter(function (k) {
        return typeof d[k] !== 'string' || d[k].trim() === '';
      });
      eq(bad, [], 'empty or non-string values in ' + lang);
    });
  });

  test('i18n', 'placeholders such as {n} match between en and ru for every key', function () {
    var en = D.i18n.dictionaries.en;
    var ru = D.i18n.dictionaries.ru;
    var mismatches = Object.keys(en).filter(function (k) {
      return ru[k] !== undefined && placeholders(en[k]) !== placeholders(ru[k]);
    });
    eq(mismatches, [], 'keys whose {placeholders} differ between en and ru');
  });

  test('i18n', 'Russian plural category follows one / few / many rules', function () {
    var cases = [
      [1, 'one'], [21, 'one'], [101, 'one'],
      [2, 'few'], [3, 'few'], [4, 'few'], [22, 'few'], [102, 'few'],
      [0, 'many'], [5, 'many'], [11, 'many'], [12, 'many'], [14, 'many'], [25, 'many'], [111, 'many'], [112, 'many'],
      [1.5, 'other']
    ];
    cases.forEach(function (c) {
      eq(D.i18n.pluralCategory(c[0], 'ru'), c[1], 'pluralCategory(' + c[0] + ', ru)');
    });
  });

  test('i18n', 'English plural category: one only for exactly 1', function () {
    eq(D.i18n.pluralCategory(1, 'en'), 'one', '1');
    eq(D.i18n.pluralCategory(0, 'en'), 'other', '0');
    eq(D.i18n.pluralCategory(2, 'en'), 'other', '2');
    eq(D.i18n.pluralCategory(21, 'en'), 'other', '21');
  });

  test('i18n', 'Russian tCount(unit.day) gives the correct form for each count', function () {
    var cases = [
      [1, '1 день'], [2, '2 дня'], [5, '5 дней'], [11, '11 дней'], [12, '12 дней'], [14, '14 дней'],
      [21, '21 день'], [22, '22 дня'], [25, '25 дней'], [111, '111 дней'], [0, '0 дней']
    ];
    withLang('ru', function () {
      cases.forEach(function (c) {
        eq(D.i18n.tCount('unit.day', c[0]), c[1], 'tCount(unit.day, ' + c[0] + ') in ru');
      });
    });
  });

  test('i18n', 'English tCount(unit.day) gives singular for 1 and plural otherwise', function () {
    withLang('en', function () {
      eq(D.i18n.tCount('unit.day', 1), '1 day', '1');
      eq(D.i18n.tCount('unit.day', 0), '0 days', '0');
      eq(D.i18n.tCount('unit.day', 2), '2 days', '2');
      eq(D.i18n.tCount('unit.day', 21), '21 days', '21');
    });
  });

  test('i18n', 'plural(n, forms) picks the Russian form and falls back to other', function () {
    withLang('ru', function () {
      eq(D.i18n.plural(2, { one: 'a', few: 'b', many: 'c', other: 'd' }), 'b', 'few');
      eq(D.i18n.plural(1, { few: 'b', other: 'd' }), 'd', 'missing one falls back to other');
    });
  });

  test('i18n', 't() fills {placeholders}, keeps unknown ones, and handles 0', function () {
    withLang('en', function () {
      eq(D.i18n.t('weather.wind', { speed: 12 }), 'Wind 12 km/h', 'number param');
      eq(D.i18n.t('weather.wind', { speed: 0 }), 'Wind 0 km/h', 'zero param');
      eq(D.i18n.t('weather.offline'), 'Offline: showing data from {time}.', 'no params: placeholder kept');
      eq(D.i18n.t('weather.offline', {}), 'Offline: showing data from {time}.', 'empty params: placeholder kept');
      eq(D.i18n.t('weather.offline', { time: 'x' }), 'Offline: showing data from x.', 'string param');
    });
    withLang('ru', function () {
      eq(D.i18n.t('weather.wind', { speed: 12 }), 'Ветер 12 км/ч', 'ru number param');
    });
  });

  test('i18n', 't() returns the key itself for an unknown key', function () {
    eq(D.i18n.t('no.such.key'), 'no.such.key', 'missing key returns the key');
  });

  test('i18n', 't() falls back to English when a Russian key is missing', function () {
    var saved = D.i18n.dictionaries.ru['nav.today'];
    try {
      delete D.i18n.dictionaries.ru['nav.today'];
      withLang('ru', function () {
        eq(D.i18n.t('nav.today'), 'Today', 'English fallback');
      });
    } finally {
      D.i18n.dictionaries.ru['nav.today'] = saved;
    }
  });

  test('i18n', 'setLang ignores unsupported languages', function () {
    withLang('en', function () {
      D.i18n.setLang('de');
      eq(D.i18n.getLang(), 'en', 'language unchanged');
    });
  });

  test('i18n', 'setLang persists the choice and updates the html lang attribute', function () {
    withLang('en', function () {
      D.i18n.setLang('ru');
      eq(D.i18n.getLang(), 'ru', 'getLang');
      eq(localStorage.getItem('daily.lang'), 'ru', "localStorage 'daily.lang'");
      eq(document.documentElement.getAttribute('lang'), 'ru', 'html lang');
    });
  });

  test('i18n', 'locale follows the language; week starts Monday in every language', function () {
    withLang('ru', function () {
      eq(D.i18n.locale(), 'ru-RU', 'ru locale');
      eq(D.i18n.weekStartsOn(), 1, 'ru week starts Monday');
    });
    withLang('en', function () {
      eq(D.i18n.locale(), 'en-US', 'en locale');
      eq(D.i18n.weekStartsOn(), 1, 'en week starts Monday too');
    });
  });

  test('i18n', 'weekdayNames(short) is indexed by getDay() (0 = Sunday)', function () {
    withLang('en', function () {
      var names = D.i18n.weekdayNames('short');
      eq(names.length, 7, 'seven names');
      ok(/^sun/i.test(names[0]), 'index 0 is Sunday, got ' + names[0]);
      ok(/^mon/i.test(names[1]), 'index 1 is Monday, got ' + names[1]);
    });
    withLang('ru', function () {
      var names = D.i18n.weekdayNames('short');
      ok(/^вс/i.test(names[0]), 'ru index 0 is Sunday, got ' + names[0]);
      ok(/^пн/i.test(names[1]), 'ru index 1 is Monday, got ' + names[1]);
    });
  });

  test('i18n', 'monthName returns the month name in the active language', function () {
    withLang('en', function () {
      eq(D.i18n.monthName(0, 'long'), 'January', 'en January');
    });
    withLang('ru', function () {
      ok(/^январ/i.test(D.i18n.monthName(0, 'long')), 'ru January, got ' + D.i18n.monthName(0, 'long'));
    });
  });

  test('i18n', 'onChange listeners run when the language changes', function () {
    var calls = [];
    D.i18n.onChange(function (lang) { calls.push(lang); });
    var prev = D.i18n.getLang();
    try {
      D.i18n.setLang('ru');
      eq(calls, ['ru'], 'listener called once with the new language');
    } finally {
      D.i18n.setLang(prev);
    }
  });

  /* ================= weather ================= */

  test('weather', 'describeCode maps known WMO codes to their i18n key and an emoji', function () {
    var cases = [
      [0, 'wx.clear'], [1, 'wx.mostlyClear'], [2, 'wx.partlyCloudy'], [3, 'wx.overcast'],
      [45, 'wx.fog'], [48, 'wx.fog'], [51, 'wx.drizzle'], [56, 'wx.freezingDrizzle'],
      [61, 'wx.rain'], [66, 'wx.freezingRain'], [71, 'wx.snow'], [77, 'wx.snowGrains'],
      [80, 'wx.showers'], [85, 'wx.snowShowers'], [95, 'wx.thunderstorm'], [96, 'wx.thunderHail'], [99, 'wx.thunderHail']
    ];
    cases.forEach(function (c) {
      var r = D.weather.describeCode(c[0]);
      eq(r.key, c[1], 'key for code ' + c[0]);
      ok(typeof r.emoji === 'string' && r.emoji.length > 0, 'emoji for code ' + c[0]);
    });
  });

  test('weather', 'describeCode returns wx.unknown for unknown codes', function () {
    [4, 999, -1, undefined, 'abc'].forEach(function (c) {
      eq(D.weather.describeCode(c).key, 'wx.unknown', 'unknown code ' + show(c));
    });
  });

  test('weather', 'describeCode(null) is unknown, not clear sky (known bug: Number(null) is 0)', function () {
    eq(D.weather.describeCode(null).key, 'wx.unknown', 'null weather code must not look like code 0');
  });

  test('weather', 'describeCode accepts numeric strings', function () {
    eq(D.weather.describeCode('61').key, 'wx.rain', 'string "61"');
  });

  test('weather', 'every describeCode key exists in both en and ru', function () {
    var codes = [0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99, 4];
    var keys = {};
    codes.forEach(function (c) { keys[D.weather.describeCode(c).key] = true; });
    var list = Object.keys(keys);
    var missing = [];
    list.forEach(function (k) {
      if (D.i18n.dictionaries.en[k] === undefined) missing.push('en:' + k);
      if (D.i18n.dictionaries.ru[k] === undefined) missing.push('ru:' + k);
    });
    eq(missing, [], 'weather keys missing from dictionaries');
  });

  test('weather', 'constants: 30-minute cache and a fallback location', function () {
    eq(D.weather.CACHE_MS, 30 * 60 * 1000, 'CACHE_MS');
    eq(typeof D.weather.DEFAULT_LOCATION.lat, 'number', 'default lat');
    eq(typeof D.weather.DEFAULT_LOCATION.lon, 'number', 'default lon');
    eq(D.weather.DEFAULT_LOCATION.fallback, true, 'default location is flagged as fallback');
  });

  /* ================= store ================= */

  // Must stay the first store test: it checks the sample data written on first run.
  test('store', 'first run seeds sample data into empty storage', function () {
    var S = D.store;
    ok(S.list('events').length >= 2, 'seeded events, got ' + S.list('events').length);
    ok(S.list('habits').length >= 2, 'seeded habits');
    ok(S.list('habitLogs').length >= 1, 'seeded habit logs');
    ok(S.list('goals').length >= 2, 'seeded goals');
    ok(S.list('milestones').length >= 1, 'seeded milestones');
    ok(S.list('notes').length >= 1, 'seeded note');
    var goalIds = S.list('goals').map(function (g) { return g.id; });
    ok(S.list('milestones').every(function (m) { return goalIds.indexOf(m.goalId) !== -1; }), 'milestones point at seeded goals');
  });

  test('store', 'isPersistent is true when localStorage is available', function () {
    eq(D.store.isPersistent(), true, 'isPersistent()');
  });

  test('store', 'collections list covers every collection the app uses', function () {
    var c = D.store.collections;
    ['events', 'habits', 'habitLogs', 'goals', 'milestones', 'notes', 'weatherCache'].forEach(function (name) {
      ok(c.indexOf(name) !== -1, 'collection ' + name);
    });
  });

  test('store', 'add sets id, createdAt, updatedAt (UTC ISO) and deletedAt null', function () {
    var it = D.store.add('notes', { title: 'T-add', body: 'b', linkedType: null, linkedId: null });
    ok(typeof it.id === 'string' && it.id.length > 0, 'id is a non-empty string');
    eq(it.createdAt, it.updatedAt, 'createdAt equals updatedAt on add');
    ok(!isNaN(Date.parse(it.createdAt)), 'createdAt parses as a date');
    ok(/Z$/.test(it.createdAt), 'createdAt is UTC (ends with Z)');
    eq(it.deletedAt, null, 'deletedAt is null');
    eq(it.title, 'T-add', 'payload kept');
  });

  test('store', 'add generates unique ids and keeps an explicit id', function () {
    var a = D.store.add('notes', { body: 'one' });
    var b = D.store.add('notes', { body: 'two' });
    ok(a.id !== b.id, 'two adds get different ids');
    var c = D.store.add('notes', { id: 'explicit-id-for-test', body: 'three' });
    eq(c.id, 'explicit-id-for-test', 'explicit id is kept');
  });

  test('store', 'add returns a copy: changing it does not change the store', function () {
    var it = D.store.add('notes', { title: 'original' });
    it.title = 'changed';
    eq(D.store.get('notes', it.id).title, 'original', 'store value unchanged');
  });

  test('store', 'get returns the item, or null for unknown ids', function () {
    var it = D.store.add('notes', { title: 'G' });
    eq(D.store.get('notes', it.id).title, 'G', 'found');
    eq(D.store.get('notes', 'does-not-exist'), null, 'unknown id is null');
  });

  test('store', 'update changes fields, keeps id and createdAt, and bumps updatedAt', function () {
    var a = D.store.add('notes', { title: 'before' });
    waitMs(5);
    var u = D.store.update('notes', a.id, { title: 'after', id: 'hacked', createdAt: '1999-01-01T00:00:00.000Z' });
    ok(u !== null, 'update returned an item');
    eq(u.title, 'after', 'title updated');
    eq(u.id, a.id, 'id cannot be changed');
    eq(u.createdAt, a.createdAt, 'createdAt cannot be changed');
    ok(u.updatedAt > a.updatedAt, 'updatedAt moved forward: ' + a.updatedAt + ' -> ' + u.updatedAt);
  });

  test('store', 'update returns null for an unknown id', function () {
    eq(D.store.update('notes', 'no-such-id', { title: 'x' }), null, 'unknown id');
  });

  test('store', 'remove soft-deletes: get and list exclude it, update refuses it, remove is idempotent', function () {
    var a = D.store.add('notes', { title: 'to-delete' });
    eq(D.store.remove('notes', a.id), true, 'first remove returns true');
    eq(D.store.get('notes', a.id), null, 'get returns null after remove');
    ok(!D.store.list('notes').some(function (n) { return n.id === a.id; }), 'list excludes it');
    eq(D.store.update('notes', a.id, { title: 'x' }), null, 'update refuses a deleted item');
    eq(D.store.remove('notes', a.id), false, 'second remove returns false');
    eq(D.store.remove('notes', 'no-such-id'), false, 'remove of unknown id returns false');
  });

  test('store', 'list keeps other items when one is removed', function () {
    var a = D.store.add('notes', { title: 'keep-a' });
    var b = D.store.add('notes', { title: 'remove-b' });
    D.store.remove('notes', b.id);
    var ids = D.store.list('notes').map(function (n) { return n.id; });
    ok(ids.indexOf(a.id) !== -1, 'kept item is listed');
    ok(ids.indexOf(b.id) === -1, 'removed item is not listed');
  });

  test('store', 'list returns copies: changing a listed item does not change the store', function () {
    var a = D.store.add('notes', { title: 'listed-original' });
    var copy = D.store.list('notes').filter(function (n) { return n.id === a.id; })[0];
    copy.title = 'mutated';
    eq(D.store.get('notes', a.id).title, 'listed-original', 'store unchanged');
  });

  test('store', 'subscribe fires on add, update and remove; unsubscribe stops it', function () {
    var n = 0;
    var unsub = D.store.subscribe(function () { n += 1; });
    var a = D.store.add('notes', { title: 'sub' });
    eq(n, 1, 'after add');
    D.store.update('notes', a.id, { title: 'sub2' });
    eq(n, 2, 'after update');
    D.store.remove('notes', a.id);
    eq(n, 3, 'after remove');
    unsub();
    D.store.add('notes', { title: 'after-unsub' });
    eq(n, 3, 'no calls after unsubscribe');
  });

  test('store', 'unknown collection name throws', function () {
    throwsError(function () { D.store.list('bogus'); }, 'list(bogus) should throw');
  });

  test('store', 'writes are saved to localStorage key daily.v1', function () {
    var a = D.store.add('notes', { title: 'persist-check' });
    var raw = JSON.parse(localStorage.getItem('daily.v1'));
    ok(raw && Array.isArray(raw.notes), 'stored payload has notes array');
    ok(raw.notes.some(function (n) { return n.id === a.id; }), 'new note is in localStorage');
  });

  /* ================= public API ================= */

  test('api', 'documented public functions are exposed on window.Daily', function () {
    var expected = {
      i18n: ['t', 'plural', 'pluralCategory', 'tCount', 'setLang', 'getLang', 'onChange', 'locale', 'weekStartsOn', 'formatDate', 'weekdayNames', 'monthName'],
      logic: ['toDateKey', 'fromDateKey', 'addDays', 'startOfWeek', 'monthGrid', 'daysInMonth', 'isLeap', 'dayDiff', 'occurrencesInRange', 'compareOccurrences', 'isDue', 'currentStreak', 'bestStreak', 'completionRate', 'goalProgress'],
      store: ['list', 'get', 'add', 'update', 'remove', 'subscribe', 'isPersistent'],
      weather: ['describeCode', 'getLocation', 'get']
    };
    var missing = [];
    Object.keys(expected).forEach(function (mod) {
      expected[mod].forEach(function (fn) {
        if (!D[mod] || typeof D[mod][fn] !== 'function') missing.push(mod + '.' + fn);
      });
    });
    eq(missing, [], 'missing functions on window.Daily');
  });

  /* ---------- Runner ---------- */

  function restoreStorage(backup) {
    try {
      if (backup.v1 === null) localStorage.removeItem('daily.v1');
      else localStorage.setItem('daily.v1', backup.v1);
    } catch (e) { /* storage unavailable */ }
    try {
      if (backup.lang === null) localStorage.removeItem('daily.lang');
      else localStorage.setItem('daily.lang', backup.lang);
    } catch (e) { /* storage unavailable */ }
    try {
      sessionStorage.removeItem('daily.tests.backup');
    } catch (e) { /* storage unavailable */ }
  }

  function runAll() {
    var pre = document.getElementById('results');
    var summary = document.getElementById('summary');
    var backup = window.__dailyBackup || null;
    var loadErrors = window.__loadErrors || [];
    var startLang = D && D.i18n ? D.i18n.getLang() : 'n/a';

    if (!D || !D.logic || !D.store || !D.i18n || !D.weather) {
      var msg = 'FAILED TO LOAD app modules. Errors: ' + (loadErrors.join('; ') || 'none reported') +
        (window.__dailyBackupError ? '\nstorage backup error: ' + window.__dailyBackupError : '');
      pre.textContent = msg;
      summary.textContent = 'FAIL 0/0';
      document.title = 'FAIL 0/0';
      window.__testResults = { passed: 0, total: 0, text: msg };
      return;
    }

    tests.forEach(function (t) {
      var rec = { group: t.group, name: t.name, ok: false, msg: '', expected: null, actual: null };
      if (t.group === 'store' && !backup) {
        rec.msg = 'Not run: could not back up localStorage, so store tests are skipped to protect real data.';
      } else {
        try {
          t.fn();
          rec.ok = true;
        } catch (e) {
          if (e && e.__assert) {
            rec.msg = e.msg;
            rec.expected = e.expected;
            rec.actual = e.actual;
          } else {
            rec.msg = 'Exception: ' + (e && e.message ? e.message : String(e));
            rec.actual = 'exception thrown';
          }
        }
      }
      records.push(rec);
    });

    try { D.i18n.setLang(startLang); } catch (e) { /* ignore */ }
    if (backup) restoreStorage(backup);

    var total = records.length;
    var passed = records.filter(function (r) { return r.ok; }).length;
    var failed = total - passed;

    var lines = [];
    lines.push('Passed ' + passed + ' / ' + total);
    lines.push('Failed ' + failed);
    lines.push('Language at start: ' + startLang + '. Real localStorage data restored: ' + (backup ? 'yes' : 'NO (backup failed)') + '.');
    if (loadErrors.length) lines.push('Load errors: ' + loadErrors.join('; '));
    lines.push('');
    var lastGroup = null;
    records.forEach(function (r) {
      if (r.group !== lastGroup) {
        lines.push('== ' + r.group);
        lastGroup = r.group;
      }
      lines.push((r.ok ? 'PASS' : 'FAIL') + '  ' + r.name);
      if (!r.ok) {
        if (r.msg) lines.push('      ' + r.msg);
        if (r.expected !== null) lines.push('      expected: ' + r.expected);
        if (r.actual !== null) lines.push('      actual:   ' + r.actual);
      }
    });

    var text = lines.join('\n');
    var head = (failed ? 'FAIL ' : 'PASS ') + passed + '/' + total;
    pre.textContent = text;
    summary.textContent = 'Passed ' + passed + ' / ' + total + (failed ? '  (' + failed + ' failed)' : '');
    document.title = head;
    window.__testResults = { passed: passed, total: total, text: text };
  }

  runAll();
})();
