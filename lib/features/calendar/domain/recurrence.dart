/// Recurrence expansion for calendar events. Pure Dart.
/// Port of expandDates / occurrencesInRange / compareOccurrences in prototype/js/logic.js.
library;

import '../../../core/utils/date_utils.dart';
import 'event.dart';

/// All occurrences of [events] whose dateKey lies in [fromKey]..[toKey] (inclusive).
/// Deleted events are skipped. Sorted by date, then time (all-day first), then title.
List<EventOccurrence> occurrencesInRange(
  List<Event> events,
  String fromKey,
  String toKey,
) {
  final out = <EventOccurrence>[];
  final from = fromDateKey(fromKey);
  final to = fromDateKey(toKey);
  if (from == null || to == null || from.isAfter(to)) return out;

  for (final ev in events) {
    if (ev.deletedAt != null) continue;
    final start = fromDateKey(ev.date);
    if (start == null || start.isAfter(to)) continue;
    for (final d in _expandDates(start, from, to, ev.repeat)) {
      out.add(EventOccurrence(event: ev, dateKey: toDateKey(d)));
    }
  }

  out.sort(compareOccurrences);
  return out;
}

int compareOccurrences(EventOccurrence a, EventOccurrence b) {
  if (a.dateKey != b.dateKey) return a.dateKey.compareTo(b.dateKey);
  final ta = a.event.time ?? '';
  final tb = b.event.time ?? '';
  if (ta != tb) {
    if (ta.isEmpty) return -1;
    if (tb.isEmpty) return 1;
    return ta.compareTo(tb);
  }
  return a.event.title.compareTo(b.event.title);
}

/// Dates a rule produces in [from]..[to], never before [start].
List<DateTime> _expandDates(
  DateTime start,
  DateTime from,
  DateTime to,
  RepeatRule rule,
) {
  final res = <DateTime>[];
  final lo = start.isAfter(from) ? start : from;
  if (lo.isAfter(to)) return res;

  switch (rule) {
    case RepeatRule.none:
      if (!start.isBefore(from) && !start.isAfter(to)) res.add(start);
    case RepeatRule.daily:
      for (var d = lo; !d.isAfter(to); d = addDays(d, 1)) {
        res.add(d);
      }
    case RepeatRule.weekly:
      final diff = dayDiff(start, lo);
      final k = (diff + 6) ~/ 7; // ceil(diff / 7)
      for (var w = addDays(start, 7 * k); !w.isAfter(to); w = addDays(w, 7)) {
        res.add(w);
      }
    case RepeatRule.monthly:
      // Months without that day (e.g. the 31st) are skipped.
      final day = start.day;
      var y = start.year;
      var m = start.month; // 1-based
      while (y < to.year || (y == to.year && m <= to.month)) {
        if (day <= daysInMonth(y, m)) {
          final cand = DateTime(y, m, day);
          if (!cand.isBefore(lo) && !cand.isAfter(to)) res.add(cand);
        }
        m += 1;
        if (m > 12) {
          m = 1;
          y += 1;
        }
      }
    case RepeatRule.yearly:
      // Feb 29 falls back to Feb 28 in non-leap years.
      for (var yy = start.year; yy <= to.year; yy++) {
        final useDay = (start.month == 2 && start.day == 29 && !isLeap(yy))
            ? 28
            : start.day;
        final c = DateTime(yy, start.month, useDay);
        if (!c.isBefore(lo) && !c.isAfter(to)) res.add(c);
      }
  }
  return res;
}
