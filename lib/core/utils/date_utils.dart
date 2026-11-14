/// Pure Dart calendar helpers. Local calendar days, Monday-first weeks.
/// Port of the date helpers in prototype/js/logic.js.
library;

final RegExp _dateKeyPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

String _pad2(int n) => n < 10 ? '0$n' : '$n';

/// Local calendar day -> 'YYYY-MM-DD'.
String toDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  return '$y-${_pad2(date.month)}-${_pad2(date.day)}';
}

/// 'YYYY-MM-DD' -> local DateTime at midnight, or null if the key is invalid.
DateTime? fromDateKey(String key) {
  final m = _dateKeyPattern.firstMatch(key);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  final date = DateTime(y, mo, d);
  if (date.month != mo || date.day != d) return null;
  return date;
}

/// Local midnight of the same calendar day.
DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

/// Local midnight [n] calendar days from [date] (negative allowed).
DateTime addDays(DateTime date, int n) =>
    DateTime(date.year, date.month, date.day + n);

/// Whole calendar days from [a] to [b] (negative if b is earlier).
int dayDiff(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day)
    .difference(DateTime.utc(a.year, a.month, a.day))
    .inDays;

/// Monday on or before [date] (weeks always start on Monday).
DateTime startOfWeek(DateTime date) {
  final s = startOfDay(date);
  final diff = (s.weekday - DateTime.monday) % 7;
  return addDays(s, -diff);
}

/// 42 local-midnight dates (6 weeks x 7 days), Monday-first, covering [month].
/// [month] is 1-based.
List<DateTime> monthGrid(int year, int month) {
  final start = startOfWeek(DateTime(year, month, 1));
  return List<DateTime>.generate(42, (i) => addDays(start, i), growable: false);
}

/// Number of days in [month] (1-based) of [year].
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

bool isLeap(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
