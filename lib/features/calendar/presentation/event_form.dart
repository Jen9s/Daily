import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/event.dart';
import 'agenda.dart';

final DateTime _firstPickableDate = DateTime(2000);
final DateTime _lastPickableDate = DateTime(2100);

/// Opens the event form in a bottom sheet. With [event] it edits that event;
/// otherwise it adds one, pre-filled with [defaultDate] ('YYYY-MM-DD').
Future<void> showEventForm(
  BuildContext context, {
  Event? event,
  String? defaultDate,
}) {
  return showFormSheet<void>(
    context,
    (_) => EventForm(event: event, defaultDate: defaultDate),
  );
}

String repeatRuleLabel(AppLocalizations l, RepeatRule rule) => switch (rule) {
  RepeatRule.none => l.repeatNone,
  RepeatRule.daily => l.repeatDaily,
  RepeatRule.weekly => l.repeatWeekly,
  RepeatRule.monthly => l.repeatMonthly,
  RepeatRule.yearly => l.repeatYearly,
};

/// Add / edit form for an event series.
class EventForm extends ConsumerStatefulWidget {
  const EventForm({super.key, this.event, this.defaultDate});

  final Event? event;
  final String? defaultDate;

  @override
  ConsumerState<EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<EventForm> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  late EventType _type;
  late RepeatRule _repeat;
  late String _date;
  String? _time;
  bool _titleError = false;

  bool get _isEdit => widget.event != null;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _type = e?.type ?? EventType.event;
    _repeat = e?.repeat ?? RepeatRule.none;
    _date = e?.date ?? widget.defaultDate ?? toDateKey(DateTime.now());
    _time = e?.time;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final current = fromDateKey(_date) ?? startOfDay(DateTime.now());
    final initial = current.isBefore(_firstPickableDate)
        ? _firstPickableDate
        : current.isAfter(_lastPickableDate)
        ? _lastPickableDate
        : current;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _firstPickableDate,
      lastDate: _lastPickableDate,
    );
    if (picked != null) setState(() => _date = toDateKey(picked));
  }

  Future<void> _pickTime() async {
    final parts = _time?.split(':');
    final initial = (parts == null || parts.length != 2)
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 9,
            minute: int.tryParse(parts[1]) ?? 0,
          );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() => _time = _formatTime(picked));
    }
  }

  static String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    final notesText = _notesCtrl.text.trim();
    final notes = notesText.isEmpty ? null : notesText;
    final repo = ref.read(eventsRepositoryProvider);
    final nav = Navigator.of(context);
    final existing = widget.event;

    if (existing == null) {
      await repo.add(
        title: title,
        type: _type,
        date: _date,
        time: _time,
        repeat: _repeat,
        notes: notes,
      );
    } else {
      await repo.update(
        existing.copyWith(
          title: title,
          type: _type,
          date: _date,
          time: () => _time,
          repeat: _repeat,
          notes: () => notes,
        ),
      );
    }
    nav.pop();
  }

  Future<void> _delete() async {
    final existing = widget.event;
    if (existing == null) return;
    final ok = await confirmDelete(context, existing.title);
    if (!ok || !mounted) return;
    final nav = Navigator.of(context);
    await ref.read(eventsRepositoryProvider).remove(existing.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final scheme = Theme.of(context).colorScheme;
    final dateValue = fromDateKey(_date) ?? startOfDay(DateTime.now());
    final dateText = DateFormat('EEEE, d MMMM y', locale).format(dateValue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _isEdit ? l.eventEditTitle : l.eventNewTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_titleError) setState(() => _titleError = false);
          },
          decoration: InputDecoration(
            labelText: l.eventTitle,
            errorText: _titleError ? l.eventTitleRequired : null,
          ),
        ),
        const SizedBox(height: 14),
        DropdownMenu<EventType>(
          expandedInsets: EdgeInsets.zero,
          label: Text(l.eventType),
          initialSelection: _type,
          enableSearch: false,
          requestFocusOnTap: false,
          dropdownMenuEntries: [
            for (final t in EventType.values)
              DropdownMenuEntry<EventType>(value: t, label: eventTypeLabel(l, t)),
          ],
          onSelected: (t) {
            if (t == null) return;
            setState(() {
              _type = t;
              // A new birthday repeats yearly by default.
              if (!_isEdit && t == EventType.birthday) {
                _repeat = RepeatRule.yearly;
              }
            });
          },
        ),
        const SizedBox(height: 14),
        _PickerField(
          label: l.eventDate,
          value: dateText,
          icon: Icons.calendar_today_rounded,
          onTap: _pickDate,
        ),
        const SizedBox(height: 14),
        _PickerField(
          label: l.eventTime,
          value: _time ?? l.todayAllDay,
          icon: Icons.schedule_rounded,
          onTap: _pickTime,
          onClear: _time == null ? null : () => setState(() => _time = null),
          clearTooltip: l.commonClear,
        ),
        const SizedBox(height: 14),
        DropdownMenu<RepeatRule>(
          // Keyed so the field shows a value changed programmatically (birthday).
          key: ValueKey(_repeat),
          expandedInsets: EdgeInsets.zero,
          label: Text(l.eventRepeat),
          initialSelection: _repeat,
          enableSearch: false,
          requestFocusOnTap: false,
          dropdownMenuEntries: [
            for (final r in RepeatRule.values)
              DropdownMenuEntry<RepeatRule>(value: r, label: repeatRuleLabel(l, r)),
          ],
          onSelected: (r) {
            if (r != null) setState(() => _repeat = r);
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _notesCtrl,
          minLines: 2,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l.eventNotes,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            if (_isEdit)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: _delete,
                child: Text(l.commonDelete),
              ),
            const Spacer(),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.commonCancel),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _save, child: Text(l.commonSave)),
          ],
        ),
      ],
    );
  }
}

/// A read-only looking input that opens a picker when tapped.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.onClear,
    this.clearTooltip,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: onClear != null
              ? IconButton(
                  tooltip: clearTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClear,
                )
              : Icon(icon),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
