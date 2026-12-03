/// Work-time rules. Pure Dart (no Flutter imports).
///
/// Required NET work: Mon-Thu 8h15m, Fri 7h00m, Sat/Sun none.
/// A 45-minute lunch is unpaid, so the time at work (presence) is the required
/// net work plus lunch: Mon-Thu 9h00m, Fri 7h45m. Weekdays are 1 = Monday ... 7 = Sunday.
///
/// Breaks ("stepped away") are unpaid too: they come on top of lunch when
/// computing the leave time and are deducted from worked time.
library;

import 'work_break.dart';

/// Unpaid lunch break, deducted from presence on workdays.
const Duration lunchBreak = Duration(minutes: 45);

/// Required net work for [weekday] (1 = Monday ... 7 = Sunday).
Duration requiredWork(int weekday) {
  switch (weekday) {
    case DateTime.monday:
    case DateTime.tuesday:
    case DateTime.wednesday:
    case DateTime.thursday:
      return const Duration(hours: 8, minutes: 15);
    case DateTime.friday:
      return const Duration(hours: 7);
    default:
      return Duration.zero;
  }
}

bool isWorkday(int weekday) => requiredWork(weekday) > Duration.zero;

/// Required time at work (presence, lunch included) for [weekday]. Zero on weekends.
Duration requiredPresence(int weekday) =>
    isWorkday(weekday) ? requiredWork(weekday) + lunchBreak : Duration.zero;

/// Local time to leave if arriving at [arrivedLocal]. Null on weekends.
DateTime? expectedLeave(DateTime arrivedLocal) {
  if (!isWorkday(arrivedLocal.weekday)) return null;
  return arrivedLocal.add(requiredPresence(arrivedLocal.weekday));
}

/// Local time to leave if arriving at [arrivedLocal], with [away] of breaks
/// added on top of the lunch-inclusive presence. Null on weekends.
DateTime? expectedLeaveWithBreaks(DateTime arrivedLocal, Duration away) {
  final base = expectedLeave(arrivedLocal);
  if (base == null) return null;
  return base.add(away < Duration.zero ? Duration.zero : away);
}

/// Net worked time between [arrived] and [left] on [weekday].
/// Workdays: presence minus lunch minus [away] (never below zero).
/// Weekends: presence minus [away] (never below zero).
Duration netWorked(
  DateTime arrived,
  DateTime left,
  int weekday, {
  Duration away = Duration.zero,
}) {
  var presence = left.difference(arrived);
  if (presence < Duration.zero) presence = Duration.zero;
  final awayTime = away < Duration.zero ? Duration.zero : away; // negative away never adds work
  var net = isWorkday(weekday) ? presence - lunchBreak - awayTime : presence - awayTime;
  if (net < Duration.zero) net = Duration.zero;
  return net;
}

/// Net worked minus required net work. Negative means undertime.
Duration balance(
  DateTime arrived,
  DateTime left,
  int weekday, {
  Duration away = Duration.zero,
}) =>
    netWorked(arrived, left, weekday, away: away) - requiredWork(weekday);

/// Live counter: net worked from [arrived] until [now] on [weekday].
Duration workedSoFar(
  DateTime arrived,
  DateTime now,
  int weekday, {
  Duration away = Duration.zero,
}) =>
    netWorked(arrived, now, weekday, away: away);

/// The break without an end, or null when all breaks are closed.
WorkBreak? openBreakOf(List<WorkBreak> breaks) {
  for (final b in breaks) {
    if (b.deletedAt == null && b.endAt == null) return b;
  }
  return null;
}

/// Total time away from desk across [breaks] (live ones only). An open break
/// counts until [now]. Each break contributes at least zero.
Duration awayTotal(List<WorkBreak> breaks, DateTime now) {
  var total = Duration.zero;
  for (final b in breaks) {
    if (b.deletedAt != null) continue;
    final end = b.endAt ?? now;
    final d = end.difference(b.startAt);
    if (d > Duration.zero) total += d;
  }
  return total;
}
