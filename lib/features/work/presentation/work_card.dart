import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/work_break.dart';
import '../domain/work_schedule.dart';
import 'work_format.dart';

enum _WorkAction { undoLeave, reset }

/// Today's work time: arrival, leaving time, live worked time and balance.
/// Sits on the Today screen under the greeting.
class WorkCard extends ConsumerStatefulWidget {
  const WorkCard({super.key});

  @override
  ConsumerState<WorkCard> createState() => _WorkCardState();
}

class _WorkCardState extends ConsumerState<WorkCard> {
  /// Weekend only: the user chose to log work anyway (until the day is reset).
  bool _logAnyway = false;

  Future<void> _editTime({
    required String todayKey,
    required DateTime today,
    required bool arrival,
    required DateTime current,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null || !mounted) return;
    final at = DateTime(today.year, today.month, today.day, picked.hour, picked.minute);
    final repo = ref.read(workRepositoryProvider);
    if (arrival) {
      await repo.setArrival(todayKey, at);
    } else {
      await repo.setDeparture(todayKey, at);
    }
  }

  Future<void> _reset(String todayKey) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.workResetConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.workResetDay),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _logAnyway = false);
    await ref.read(workRepositoryProvider).clearDay(todayKey);
  }

  void _showBreaks(String todayKey) {
    showFormSheet<void>(context, (_) => _BreaksSheet(dateKey: todayKey));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    final todayKey = ref.watch(todayKeyProvider);
    final today = fromDateKey(todayKey) ?? startOfDay(DateTime.now());
    final day = ref.watch(workDayProvider(todayKey)).value;
    final breaks = ref.watch(workBreaksProvider(todayKey)).value ?? const <WorkBreak>[];
    final repo = ref.read(workRepositoryProvider);
    final weekday = today.weekday;

    final arrived = day?.arrivedAt?.toLocal();
    final left = day?.leftAt?.toLocal();
    final hasEntry = arrived != null || left != null;

    final Widget body;
    if (!isWorkday(weekday) && !hasEntry && !_logAnyway) {
      body = _WeekendBody(onLogAnyway: () => setState(() => _logAnyway = true));
    } else if (arrived == null) {
      body = _ArriveBody(onArrive: () => repo.setArrival(todayKey, DateTime.now()));
    } else if (left == null) {
      body = _WorkingBody(
        arrived: arrived,
        weekday: weekday,
        breaks: breaks,
        onLeave: () => repo.setDeparture(todayKey, DateTime.now()),
        onStepAway: () => repo.startBreak(todayKey, DateTime.now()),
        onBack: () => repo.endBreak(todayKey, DateTime.now()),
        onShowBreaks: () => _showBreaks(todayKey),
        onEditArrival: () => _editTime(
          todayKey: todayKey,
          today: today,
          arrival: true,
          current: arrived,
        ),
      );
    } else {
      body = _DoneBody(
        arrived: arrived,
        left: left,
        weekday: weekday,
        breaks: breaks,
        onShowBreaks: () => _showBreaks(todayKey),
        onEditArrival: () => _editTime(
          todayKey: todayKey,
          today: today,
          arrival: true,
          current: arrived,
        ),
        onEditLeave: () => _editTime(
          todayKey: todayKey,
          today: today,
          arrival: false,
          current: left,
        ),
      );
    }

    return SectionCard(
      title: l.workTitle,
      trailing: day == null
          ? null
          : PopupMenuButton<_WorkAction>(
              icon: Icon(Icons.more_vert_rounded, color: p.muted),
              onSelected: (action) => switch (action) {
                _WorkAction.undoLeave => repo.clearDeparture(todayKey),
                _WorkAction.reset => _reset(todayKey),
              },
              itemBuilder: (_) => [
                if (left != null)
                  PopupMenuItem(value: _WorkAction.undoLeave, child: Text(l.workUndoLeave)),
                PopupMenuItem(
                  value: _WorkAction.reset,
                  child: Text(l.workResetDay, style: TextStyle(color: scheme.error)),
                ),
              ],
            ),
      child: body,
    );
  }
}

/// Tappable time ("Arrived 09:02") that opens a time picker.
class _TimeLink extends StatelessWidget {
  const _TimeLink({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: AppLocalizations.of(context).workEditTime,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            text,
            style: TextStyle(
              color: context.palette.muted,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Away in total: 25 min" — tapping opens the list of breaks.
class _AwayTotalLink extends StatelessWidget {
  const _AwayTotalLink({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(Icons.coffee_rounded, size: 16, color: p.muted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekendBody extends StatelessWidget {
  const _WeekendBody({required this.onLogAnyway});

  final VoidCallback onLogAnyway;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            l.workWeekend,
            style: TextStyle(color: context.palette.muted, fontSize: 15),
          ),
        ),
        TextButton(onPressed: onLogAnyway, child: Text(l.workLogAnyway)),
      ],
    );
  }
}

class _ArriveBody extends StatelessWidget {
  const _ArriveBody({required this.onArrive});

  final Future<void> Function() onArrive;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      onPressed: () => onArrive(),
      child: Text(l.workArrive, textAlign: TextAlign.center),
    );
  }
}

/// Arrived, not yet left. Shows either the working state (live worked time,
/// "Step away") or the away state (open break, "I'm back"). Owns a one-minute
/// timer, so the counters stay current while it is shown, also during a break.
class _WorkingBody extends StatefulWidget {
  const _WorkingBody({
    required this.arrived,
    required this.weekday,
    required this.breaks,
    required this.onLeave,
    required this.onStepAway,
    required this.onBack,
    required this.onShowBreaks,
    required this.onEditArrival,
  });

  final DateTime arrived;
  final int weekday;
  final List<WorkBreak> breaks;
  final Future<void> Function() onLeave;
  final Future<void> Function() onStepAway;
  final Future<void> Function() onBack;
  final VoidCallback onShowBreaks;
  final VoidCallback onEditArrival;

  @override
  State<_WorkingBody> createState() => _WorkingBodyState();
}

class _WorkingBodyState extends State<_WorkingBody> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final away = awayTotal(widget.breaks, now);
    final open = openBreakOf(widget.breaks);
    final worked = workedSoFar(widget.arrived, now, widget.weekday, away: away);
    final leave = expectedLeaveWithBreaks(widget.arrived, away);
    final target = requiredWork(widget.weekday);
    final percent = target == Duration.zero
        ? 0
        : (worked.inSeconds * 100 / target.inSeconds).clamp(0, 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 2,
          children: [
            _TimeLink(
              text: l.workArrivedAt(formatClock(widget.arrived)),
              onTap: widget.onEditArrival,
            ),
            if (leave != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  l.workLeaveAt(formatClock(leave)),
                  style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l.workWorked(formatWorkDuration(l, worked)),
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (target > Duration.zero) ...[
          const SizedBox(height: 10),
          DailyProgressBar(percent: percent),
        ],
        if (open != null) ...[
          const SizedBox(height: 12),
          _AwayPanel(
            since: formatClock(open.startAt.toLocal()),
            current: formatWorkDuration(l, _openFor(open, now)),
          ),
        ],
        if (away > Duration.zero) ...[
          const SizedBox(height: 4),
          _AwayTotalLink(
            text: l.workAwayTotal(formatWorkDuration(l, away)),
            onTap: widget.onShowBreaks,
          ),
        ],
        const SizedBox(height: 14),
        if (open == null)
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => widget.onLeave(),
                  child: Text(l.workLeave, overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => widget.onStepAway(),
                  icon: const Icon(Icons.coffee_rounded, size: 18),
                  label: Text(l.workStepAway, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          )
        else ...[
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            onPressed: () => widget.onBack(),
            child: Text(l.workBack, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: () => widget.onLeave(),
            child: Text(l.workLeave),
          ),
        ],
      ],
    );
  }
}

/// Length of [b] up to [now] (open breaks have no end yet). Never negative.
Duration _openFor(WorkBreak b, DateTime now) {
  final d = now.difference(b.startAt);
  return d < Duration.zero ? Duration.zero : d;
}

/// Away state: when the break started and how long it has lasted so far.
class _AwayPanel extends StatelessWidget {
  const _AwayPanel({required this.since, required this.current});

  final String since;
  final String current;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.workAwaySince(since),
            style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            l.workAwayFor(current),
            style: TextStyle(color: p.accentText, fontWeight: FontWeight.w800, fontSize: 17),
          ),
        ],
      ),
    );
  }
}

/// Arrived and left: net worked time and the balance against the requirement.
/// Breaks are deducted from the worked time.
class _DoneBody extends StatelessWidget {
  const _DoneBody({
    required this.arrived,
    required this.left,
    required this.weekday,
    required this.breaks,
    required this.onShowBreaks,
    required this.onEditArrival,
    required this.onEditLeave,
  });

  final DateTime arrived;
  final DateTime left;
  final int weekday;
  final List<WorkBreak> breaks;
  final VoidCallback onShowBreaks;
  final VoidCallback onEditArrival;
  final VoidCallback onEditLeave;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final away = awayTotal(breaks, left);
    final net = netWorked(arrived, left, weekday, away: away);
    final bal = balance(arrived, left, weekday, away: away);
    final kind = balanceKindOf(bal);

    final (balanceText, balanceColor) = switch (kind) {
      BalanceKind.overtime => (l.workOvertime(formatWorkDuration(l, bal)), p.accentText),
      BalanceKind.undertime => (l.workUndertime(formatWorkDuration(l, bal)), scheme.error),
      BalanceKind.exact => (l.workExact, p.muted),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 2,
          children: [
            _TimeLink(text: l.workArrivedAt(formatClock(arrived)), onTap: onEditArrival),
            _TimeLink(text: l.workLeftAt(formatClock(left)), onTap: onEditLeave),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l.workWorked(formatWorkDuration(l, net)),
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          balanceText,
          style: TextStyle(color: balanceColor, fontWeight: FontWeight.w700, fontSize: 15),
        ),
        if (away > Duration.zero) ...[
          const SizedBox(height: 4),
          _AwayTotalLink(
            text: l.workAwayTotal(formatWorkDuration(l, away)),
            onTap: onShowBreaks,
          ),
        ],
        if (isWorkday(weekday)) ...[
          const SizedBox(height: 6),
          Text(l.workLunchNote, style: TextStyle(color: p.muted, fontSize: 13)),
        ],
      ],
    );
  }
}

/// Bottom sheet listing the day's breaks, each with a delete icon.
/// Watches the breaks itself, so deletions update the list in place.
class _BreaksSheet extends ConsumerWidget {
  const _BreaksSheet({required this.dateKey});

  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final p = context.palette;
    final breaks = ref.watch(workBreaksProvider(dateKey)).value ?? const <WorkBreak>[];
    final repo = ref.read(workRepositoryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Text(
            l.workBreaksTitle,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        if (breaks.isEmpty)
          EmptyHint(l.workBreaksEmpty)
        else
          for (final b in breaks)
            _BreakTile(
              label: _breakLabel(l, b),
              color: p.muted,
              onDelete: () async {
                final label = _breakLabel(l, b);
                final ok = await confirmDelete(context, label);
                if (!ok) return;
                await repo.removeBreak(b.id);
              },
            ),
      ],
    );
  }
}

/// "14:02–14:20 · 18 min" for a closed break, "14:02 – …" while it is open.
String _breakLabel(AppLocalizations l, WorkBreak b) {
  final from = formatClock(b.startAt.toLocal());
  final end = b.endAt;
  if (end == null) return l.workBreakOpen(from);
  final length = end.difference(b.startAt);
  return l.workBreakItem(
    from,
    formatClock(end.toLocal()),
    formatWorkDuration(l, length < Duration.zero ? Duration.zero : length),
  );
}

class _BreakTile extends StatelessWidget {
  const _BreakTile({required this.label, required this.color, required this.onDelete});

  final String label;
  final Color color;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        IconButton(
          tooltip: l.commonDelete,
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () => onDelete(),
        ),
      ],
    );
  }
}
