/// Work-time rules. Pure Dart (no Flutter imports).
///
/// Required NET work: Mon-Thu 8h15m, Fri 7h00m, Sat/Sun none.
/// A 45-minute lunch is unpaid, so the time at work (presence) is the required
/// net work plus lunch: Mon-Thu 9h00m, Fri 7h45m. Weekdays are 1 = Monday ... 7 = Sunday.
library;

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

/// Net worked time between [arrived] and [left] on [weekday].
/// Workdays: presence minus lunch (never below zero).
/// Weekends: presence (never below zero).
Duration netWorked(DateTime arrived, DateTime left, int weekday) {
  var presence = left.difference(arrived);
  if (presence < Duration.zero) presence = Duration.zero;
  if (!isWorkday(weekday)) return presence;
  final net = presence - lunchBreak;
  return net < Duration.zero ? Duration.zero : net;
}

/// Net worked minus required net work. Negative means undertime.
Duration balance(DateTime arrived, DateTime left, int weekday) =>
    netWorked(arrived, left, weekday) - requiredWork(weekday);

/// Live counter: net worked from [arrived] until [now] on [weekday].
Duration workedSoFar(DateTime arrived, DateTime now, int weekday) =>
    netWorked(arrived, now, weekday);
