import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../goals/domain/goal.dart';
import '../domain/event.dart';
import 'agenda.dart';
import 'event_form.dart';

/// Local midnight of the 'YYYY-MM-DD' key, falling back to the device clock.
DateTime _dayFromKey(String key) => fromDateKey(key) ?? startOfDay(DateTime.now());

/// Month grid with a selected-day panel. Visible month and selected day are widget state.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  /// First day of the visible month (local midnight).
  late DateTime _visibleMonth;

  /// Selected day (local midnight).
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final today = _dayFromKey(ref.read(todayKeyProvider));
    _visibleMonth = DateTime(today.year, today.month, 1);
    _selected = today;
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
    });
  }

  void _goToToday() {
    final today = _dayFromKey(ref.read(todayKeyProvider));
    setState(() {
      _visibleMonth = DateTime(today.year, today.month, 1);
      _selected = today;
    });
  }

  Future<void> _deleteEvent(Event event) async {
    final ok = await confirmDelete(context, event.title);
    if (!ok || !mounted) return;
    await ref.read(eventsRepositoryProvider).remove(event.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final p = context.palette;

    final todayKey = ref.watch(todayKeyProvider);
    final events = ref.watch(eventsProvider).value ?? const <Event>[];
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final milestones = ref.watch(milestonesProvider).value ?? const <Milestone>[];

    final grid = monthGrid(_visibleMonth.year, _visibleMonth.month);
    final dotKeys = datesWithItems(
      events: events,
      goals: goals,
      milestones: milestones,
      fromKey: toDateKey(grid.first),
      toKey: toDateKey(grid.last),
    );

    final selectedKey = toDateKey(_selected);
    final agenda = buildAgenda(
      dateKey: selectedKey,
      events: events,
      goals: goals,
      milestones: milestones,
    );

    final weekdayFormat = DateFormat('E', locale);
    final weekdayNames = [
      for (final d in grid.take(7)) weekdayFormat.format(d).toUpperCase(),
    ];
    final dayLabelFormat = DateFormat('EEEE, d MMMM y', locale);
    final monthTitle = capitalizeFirst(
      DateFormat('LLLL y', locale).format(_visibleMonth),
    );
    final monthKey = '${_visibleMonth.year}-${_visibleMonth.month}';

    return ListView(
      padding: pagePadding,
      children: [
        // Month header.
        Row(
          children: [
            _RoundIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l.calPrev,
              onPressed: () => _shiftMonth(-1),
            ),
            Expanded(
              child: Text(
                monthTitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            _RoundIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l.calNext,
              onPressed: () => _shiftMonth(1),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Toolbar.
        Row(
          children: [
            FilledButton.tonal(onPressed: _goToToday, child: Text(l.calToday)),
            const Spacer(),
            FilledButton(
              onPressed: () => showEventForm(context, defaultDate: selectedKey),
              child: Text(l.calAddEvent),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Month grid. Swiping left/right changes the month.
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -300) {
              _shiftMonth(1);
            } else if (v > 300) {
              _shiftMonth(-1);
            }
          },
          child: SectionCard(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Text(
                          weekdayNames[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: i >= 5 ? p.accentText : p.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: GridView.count(
                    key: ValueKey(monthKey),
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 1,
                    children: [
                      for (final d in grid)
                        _DayCell(
                          key: ValueKey(toDateKey(d)),
                          date: d,
                          label: dayLabelFormat.format(d),
                          inMonth: d.month == _visibleMonth.month,
                          isToday: toDateKey(d) == todayKey,
                          isSelected: toDateKey(d) == selectedKey,
                          hasDot: dotKeys.contains(toDateKey(d)),
                          onTap: () => setState(() => _selected = d),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Selected day panel.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(selectedKey),
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _DateBadge(date: _selected, locale: locale),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              capitalizeFirst(DateFormat('EEEE', locale).format(_selected)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              DateFormat('d MMMM y', locale).format(_selected),
                              style: TextStyle(color: p.muted, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AgendaList(
                    items: agenda,
                    emptyText: l.calNoItems,
                    onEdit: (e) => showEventForm(context, event: e),
                    onDelete: _deleteEvent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Circular month-navigation button on a soft card-coloured disc.
class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      shadowColor: scheme.shadow,
      elevation: 2,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }
}

/// One day of the month grid: circular, with today / selected / dot states.
class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.date,
    required this.label,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.hasDot,
    required this.onTap,
  });

  final DateTime date;

  /// Full spoken date for accessibility.
  final String label;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool hasDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    final weekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    Color textColor;
    FontWeight weight;
    BoxDecoration? decoration;

    if (isSelected) {
      textColor = p.onAccent;
      weight = FontWeight.w800;
      decoration = BoxDecoration(
        shape: BoxShape.circle,
        color: p.accent,
        boxShadow: [
          BoxShadow(
            color: p.accent.withValues(alpha: 0.45),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );
    } else if (isToday) {
      textColor = p.accentText;
      weight = FontWeight.w800;
      decoration = BoxDecoration(shape: BoxShape.circle, color: p.accentSoft);
    } else if (!inMonth) {
      textColor = scheme.outline;
      weight = FontWeight.w500;
    } else if (weekend) {
      textColor = p.accentText;
      weight = FontWeight.w600;
    } else {
      textColor = scheme.onSurface;
      weight = FontWeight.w600;
    }

    Widget circle = Container(
      decoration: decoration,
      alignment: Alignment.center,
      // Number with the event dot underneath (a transparent dot keeps every number at the same height).
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 5),
          Text(
            '${date.day}',
            textScaler: TextScaler.noScaling, // the grid is sized for this; large system fonts would overflow the circle
            style: TextStyle(color: textColor, fontSize: 15, fontWeight: weight, height: 1.1),
          ),
          const SizedBox(height: 2),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: !hasDot ? Colors.transparent : (isSelected ? p.onAccent : p.accent),
            ),
          ),
        ],
      ),
    );

    if (isSelected) {
      // Little "pop" each time a day becomes selected.
      circle = TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.7, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
        child: circle,
      );
    }

    return Semantics(
      label: label,
      button: true,
      selected: isSelected,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: circle,
      ),
    );
  }
}

/// 56x56 soft badge with the day number and the short month.
class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date, required this.locale});

  final DateTime date;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final month = DateFormat('MMM', locale).format(date).replaceAll('.', '').toUpperCase();
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${date.day}',
            style: TextStyle(
              color: p.accentText,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            month,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.accentText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
