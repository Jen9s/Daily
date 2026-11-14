import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../goals/domain/goal.dart';
import '../domain/event.dart';
import '../domain/recurrence.dart';

// ---------------------------------------------------------------------------
// Pure logic (no widgets). Shared by the Today agenda and the Calendar day panel.
// ---------------------------------------------------------------------------

enum AgendaKind { event, goal, milestone }

/// One row of an agenda: an event occurrence, a goal deadline or a milestone deadline.
class AgendaItem {
  const AgendaItem({
    required this.kind,
    required this.id,
    required this.title,
    this.time,
    this.event,
    this.goalTitle,
  });

  final AgendaKind kind;

  /// Event series id, goal id or milestone id.
  final String id;
  final String title;

  /// 'HH:MM' for timed events; null for all-day rows (events, goals, milestones).
  final String? time;

  /// Set for event rows (used for edit/delete).
  final Event? event;

  /// Milestones only: title of the parent goal, when it is known.
  final String? goalTitle;
}

/// Agenda for one day ('YYYY-MM-DD'): all-day rows first (events without a time,
/// goal deadlines, milestone deadlines), then timed events in time order.
/// Done milestones are left out. Deleted rows are skipped.
List<AgendaItem> buildAgenda({
  required String dateKey,
  required List<Event> events,
  required List<Goal> goals,
  required List<Milestone> milestones,
}) {
  final allDay = <AgendaItem>[];
  final timed = <AgendaItem>[];

  // occurrencesInRange is already sorted by time (all-day first), then title.
  for (final occ in occurrencesInRange(events, dateKey, dateKey)) {
    final ev = occ.event;
    final item = AgendaItem(
      kind: AgendaKind.event,
      id: ev.id,
      title: ev.title,
      time: ev.time,
      event: ev,
    );
    (ev.time == null || ev.time!.isEmpty ? allDay : timed).add(item);
  }

  final liveGoals = goals.where((g) => g.deletedAt == null).toList();

  for (final g in liveGoals) {
    if (g.deadline == dateKey) {
      allDay.add(AgendaItem(kind: AgendaKind.goal, id: g.id, title: g.title));
    }
  }

  for (final m in milestones) {
    if (m.deletedAt != null || m.done || m.deadline != dateKey) continue;
    String? goalTitle;
    for (final g in liveGoals) {
      if (g.id == m.goalId) {
        goalTitle = g.title;
        break;
      }
    }
    allDay.add(
      AgendaItem(
        kind: AgendaKind.milestone,
        id: m.id,
        title: m.title,
        goalTitle: goalTitle,
      ),
    );
  }

  return [...allDay, ...timed];
}

/// Date keys in [fromKey]..[toKey] that have at least one event occurrence,
/// goal deadline or milestone deadline (used for the calendar dots).
Set<String> datesWithItems({
  required List<Event> events,
  required List<Goal> goals,
  required List<Milestone> milestones,
  required String fromKey,
  required String toKey,
}) {
  bool inRange(String? key) =>
      key != null && key.compareTo(fromKey) >= 0 && key.compareTo(toKey) <= 0;

  final keys = <String>{};
  for (final occ in occurrencesInRange(events, fromKey, toKey)) {
    keys.add(occ.dateKey);
  }
  for (final g in goals) {
    if (g.deletedAt == null && inRange(g.deadline)) keys.add(g.deadline!);
  }
  for (final m in milestones) {
    if (m.deletedAt == null && inRange(m.deadline)) keys.add(m.deadline!);
  }
  return keys;
}

/// Capitalises the first letter only ("суббота" -> "Суббота").
String capitalizeFirst(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

/// Translated event type name.
String eventTypeLabel(AppLocalizations l, EventType type) => switch (type) {
  EventType.event => l.typeEvent,
  EventType.meeting => l.typeMeeting,
  EventType.birthday => l.typeBirthday,
  EventType.classes => l.typeClass,
  EventType.reminder => l.typeReminder,
};

/// Emoji shown next to an event of this type.
String eventTypeIcon(EventType type) => switch (type) {
  EventType.event => '📌',
  EventType.meeting => '👥',
  EventType.birthday => '🎂',
  EventType.classes => '📚',
  EventType.reminder => '⏰',
};

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// Agenda rows. Event rows get Edit/Delete buttons when the callbacks are given.
class AgendaList extends StatelessWidget {
  const AgendaList({
    super.key,
    required this.items,
    required this.emptyText,
    this.onEdit,
    this.onDelete,
  });

  final List<AgendaItem> items;
  final String emptyText;
  final void Function(Event event)? onEdit;
  final void Function(Event event)? onDelete;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return EmptyHint(emptyText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in items)
          _AgendaRow(
            item: item,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
      ],
    );
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({required this.item, this.onEdit, this.onDelete});

  final AgendaItem item;
  final void Function(Event event)? onEdit;
  final void Function(Event event)? onDelete;

  String _icon() => switch (item.kind) {
    AgendaKind.event => eventTypeIcon(item.event!.type),
    AgendaKind.goal => '🎯',
    AgendaKind.milestone => '🔹',
  };

  String _subtitle(AppLocalizations l) => switch (item.kind) {
    AgendaKind.event => eventTypeLabel(l, item.event!.type),
    AgendaKind.goal => l.todayGoalDeadline,
    AgendaKind.milestone => item.goalTitle == null
        ? l.todayMilestoneDeadline
        : '${item.goalTitle} · ${l.todayMilestoneDeadline}',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    final event = item.event;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  item.time ?? l.todayAllDay,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: scheme.surfaceContainerHigh, shape: BoxShape.circle),
                child: Text(_icon(), style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      _subtitle(l),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (event != null && (onEdit != null || onDelete != null))
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onEdit != null)
                  TextButton(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
                    onPressed: () => onEdit?.call(event),
                    child: Text(l.commonEdit),
                  ),
                if (onDelete != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.error,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () => onDelete?.call(event),
                    child: Text(l.commonDelete),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
