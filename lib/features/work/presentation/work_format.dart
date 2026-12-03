/// Work-time formatting helpers. No widgets; the ARB lookups only need the
/// [AppLocalizations] instance.
library;

import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';

/// Direction of the balance against the required work time.
enum BalanceKind { overtime, undertime, exact }

/// Positive balance = overtime, negative = undertime, zero (under a minute) = exact.
BalanceKind balanceKindOf(Duration balance) {
  final minutes = balance.inMinutes;
  if (minutes > 0) return BalanceKind.overtime;
  if (minutes < 0) return BalanceKind.undertime;
  return BalanceKind.exact;
}

/// "8 h 15 min" / "8 ч 15 мин", or "45 min" / "45 мин" when under an hour.
/// The sign is dropped; callers add "+" or wording themselves.
String formatWorkDuration(AppLocalizations l, Duration d) {
  final total = d.inMinutes.abs();
  final h = total ~/ 60;
  final m = total % 60;
  return h == 0 ? l.durationM(m) : l.durationHM(h, m);
}

/// Local clock time as 'HH:mm'.
String formatClock(DateTime local) => DateFormat('HH:mm').format(local);
