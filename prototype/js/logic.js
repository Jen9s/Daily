/* Pure logic: dates, event recurrence, habit streaks, goal progress.
 * No DOM, no store access. Exposes window.Daily.logic. */
(function () {
  'use strict';

  var root = (window.Daily = window.Daily || {});
  var DAY_MS = 86400000;
  var REPEATS = ['none', 'daily', 'weekly', 'monthly', 'yearly'];

  function pad(n) {
    return (n < 10 ? '0' : '') + n;
  }

  /* Date -> 'YYYY-MM-DD' in local time. */
  function toDateKey(date) {
    return date.getFullYear() + '-' + pad(date.getMonth() + 1) + '-' + pad(date.getDate());
  }

  /* 'YYYY-MM-DD' -> local Date at midnight, or null if invalid. */
  function fromDateKey(key) {
    if (typeof key !== 'string') return null;
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(key);
    if (!m) return null;
    var y = Number(m[1]);
    var mo = Number(m[2]) - 1;
    var d = Number(m[3]);
    var date = new Date(y, mo, d);
    if (date.getMonth() !== mo || date.getDate() !== d) return null;
    return date;
  }

  function asDate(v) {
    return typeof v === 'string' ? fromDateKey(v) : v;
  }

  function startOfDay(v) {
    var d = asDate(v);
    return new Date(d.getFullYear(), d.getMonth(), d.getDate());
  }

  /* Returns a new local-midnight Date n days from date (negative allowed). */
  function addDays(v, n) {
    var d = asDate(v);
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
  }

  /* Monday (1) or Sunday (0) on or before date. */
  function startOfWeek(v, weekStartsOn) {
    var d = startOfDay(v);
    var ws = typeof weekStartsOn === 'number' ? weekStartsOn : 1;
    var diff = (d.getDay() - ws + 7) % 7;
    return addDays(d, -diff);
  }

  function daysInMonth(year, month) {
    return new Date(year, month + 1, 0).getDate();
  }

  function isLeap(year) {
    return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
  }

  /* Whole days from a to b (local calendar days). */
  function dayDiff(a, b) {
    return Math.round((startOfDay(b) - startOfDay(a)) / DAY_MS);
  }

  /* Flat array of 42 Dates (6 weeks x 7 days) covering the month, starting at weekStartsOn. */
  function monthGrid(year, month, weekStartsOn) {
    var start = startOfWeek(new Date(year, month, 1), weekStartsOn);
    var out = [];
    for (var i = 0; i < 42; i++) {
      out.push(addDays(start, i));
    }
    return out;
  }

  /* All dates a recurring rule produces in [from, to], never before start. */
  function expandDates(start, from, to, rule) {
    var res = [];
    var lo = start > from ? start : from;
    if (lo > to) return res;

    if (rule === 'daily') {
      for (var d = lo; d <= to; d = addDays(d, 1)) {
        res.push(d);
      }
    } else if (rule === 'weekly') {
      var k = Math.ceil(dayDiff(start, lo) / 7);
      for (var w = addDays(start, 7 * k); w <= to; w = addDays(w, 7)) {
        res.push(w);
      }
    } else if (rule === 'monthly') {
      var day = start.getDate();
      var y = start.getFullYear();
      var m = start.getMonth();
      var endY = to.getFullYear();
      var endM = to.getMonth();
      while (y < endY || (y === endY && m <= endM)) {
        if (day <= daysInMonth(y, m)) {
          var cand = new Date(y, m, day);
          if (cand >= lo && cand <= to) res.push(cand);
        }
        m += 1;
        if (m > 11) {
          m = 0;
          y += 1;
        }
      }
    } else if (rule === 'yearly') {
      var mon = start.getMonth();
      var dd = start.getDate();
      for (var yy = start.getFullYear(); yy <= to.getFullYear(); yy++) {
        var useDay = dd;
        if (mon === 1 && dd === 29 && !isLeap(yy)) useDay = 28;
        var c = new Date(yy, mon, useDay);
        if (c >= lo && c <= to) res.push(c);
      }
    } else {
      // 'none' (and unknown rules): single occurrence on the start date.
      if (start >= from && start <= to) res.push(start);
    }
    return res;
  }

  function compareOccurrences(a, b) {
    if (a.dateKey !== b.dateKey) return a.dateKey < b.dateKey ? -1 : 1;
    var ta = a.event.time || '';
    var tb = b.event.time || '';
    if (ta !== tb) {
      if (!ta) return -1;
      if (!tb) return 1;
      return ta < tb ? -1 : 1;
    }
    var na = a.event.title || '';
    var nb = b.event.title || '';
    if (na === nb) return 0;
    return na < nb ? -1 : 1;
  }

  /* events: array of event objects. Returns [{event, dateKey}] sorted by date, then time (no-time first). */
  function occurrencesInRange(events, fromKey, toKey) {
    var out = [];
    var from = fromDateKey(fromKey);
    var to = fromDateKey(toKey);
    if (!from || !to || from > to || !Array.isArray(events)) return out;

    events.forEach(function (ev) {
      if (!ev || ev.deletedAt) return;
      var start = fromDateKey(ev.date);
      if (!start || start > to) return;
      var rule = REPEATS.indexOf(ev.repeat) === -1 ? 'none' : ev.repeat;
      expandDates(start, from, to, rule).forEach(function (d) {
        out.push({ event: ev, dateKey: toDateKey(d) });
      });
    });

    out.sort(compareOccurrences);
    return out;
  }

  /* ---------- Habits ---------- */

  function isDue(habit, dateKey) {
    if (!habit) return false;
    var sched = habit.schedule || { type: 'daily' };
    if (sched.type === 'weekdays') {
      var d = fromDateKey(dateKey);
      if (!d || !Array.isArray(sched.days)) return false;
      var dow = d.getDay();
      return sched.days.some(function (x) {
        return Number(x) === dow;
      });
    }
    return true;
  }

  /* Set of completed dateKeys for one habit. */
  function doneKeys(habitId, logs) {
    var set = {};
    (logs || []).forEach(function (l) {
      if (l && !l.deletedAt && l.habitId === habitId) set[l.dateKey] = true;
    });
    return set;
  }

  /* Consecutive completed DUE days ending today. If today is due but not done yet,
   * the streak is kept (counted from yesterday). Non-due days neither count nor break it. */
  function currentStreak(habit, logs, todayKey) {
    if (!habit) return 0;
    var done = doneKeys(habit.id, logs);
    var cur = fromDateKey(todayKey);
    if (!cur) return 0;
    var streak = 0;
    for (var i = 0; i < 3660; i++) {
      var key = toDateKey(cur);
      if (isDue(habit, key)) {
        if (done[key]) {
          streak += 1;
        } else if (i > 0) {
          break;
        }
      }
      cur = addDays(cur, -1);
    }
    return streak;
  }

  /* Longest run of consecutive completed due days across all logs. */
  function bestStreak(habit, logs) {
    if (!habit) return 0;
    var done = doneKeys(habit.id, logs);
    var keys = Object.keys(done).filter(function (k) {
      return fromDateKey(k) !== null;
    }).sort();
    if (!keys.length) return 0;
    var cur = fromDateKey(keys[0]);
    var end = fromDateKey(keys[keys.length - 1]);
    var run = 0;
    var best = 0;
    for (; cur <= end; cur = addDays(cur, 1)) {
      var key = toDateKey(cur);
      if (!isDue(habit, key)) continue;
      if (done[key]) {
        run += 1;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best;
  }

  /* Percent of due days completed in the last `days` days (today included).
   * A due day today that is not done yet is left out of the denominator. Returns 0..100. */
  function completionRate(habit, logs, days, todayKey) {
    if (!habit || !(days > 0)) return 0;
    var done = doneKeys(habit.id, logs);
    var cur = fromDateKey(todayKey);
    if (!cur) return 0;
    var due = 0;
    var hit = 0;
    for (var i = 0; i < days; i++) {
      var key = toDateKey(cur);
      if (isDue(habit, key)) {
        if (done[key]) {
          due += 1;
          hit += 1;
        } else if (i > 0) {
          due += 1;
        }
      }
      cur = addDays(cur, -1);
    }
    if (due === 0) return 0;
    return Math.max(0, Math.min(100, Math.round((hit / due) * 100)));
  }

  /* ---------- Goals ---------- */

  function clamp(n, lo, hi) {
    return Math.min(hi, Math.max(lo, n));
  }

  /* Returns integer 0..100. */
  function goalProgress(goal, milestones, logs) {
    if (!goal) return 0;
    var mode = goal.mode || 'manual';
    var value = 0;

    if (mode === 'manual') {
      value = Number(goal.manualProgress) || 0;
    } else if (mode === 'milestones') {
      var ms = (milestones || []).filter(function (m) {
        return m && !m.deletedAt && m.goalId === goal.id;
      });
      if (ms.length) {
        var doneCount = ms.filter(function (m) {
          return !!m.done;
        }).length;
        value = (100 * doneCount) / ms.length;
      }
    } else if (mode === 'habit') {
      var target = Number(goal.target) || 0;
      if (target > 0 && goal.habitId) {
        var seen = {};
        var count = 0;
        (logs || []).forEach(function (l) {
          if (l && !l.deletedAt && l.habitId === goal.habitId && !seen[l.dateKey]) {
            seen[l.dateKey] = true;
            count += 1;
          }
        });
        value = (100 * count) / target;
      }
    }
    return clamp(Math.round(value), 0, 100);
  }

  root.logic = {
    toDateKey: toDateKey,
    fromDateKey: fromDateKey,
    addDays: addDays,
    startOfWeek: startOfWeek,
    monthGrid: monthGrid,
    daysInMonth: daysInMonth,
    isLeap: isLeap,
    dayDiff: dayDiff,
    occurrencesInRange: occurrencesInRange,
    compareOccurrences: compareOccurrences,
    isDue: isDue,
    currentStreak: currentStreak,
    bestStreak: bestStreak,
    completionRate: completionRate,
    goalProgress: goalProgress
  };
})();
