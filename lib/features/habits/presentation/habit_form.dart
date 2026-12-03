import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/habit.dart';
import 'habit_icon.dart';

const _iconPicks = [
  '📖', '🏃', '💧', '🧘', '🥗', '💤', '🎸', '✍️', '🚶', '💊', '🧹', '🌱', //
  '⚽', '🏀', '🏋️', '🚴', '🏊', // sports
  '🎮', '🕹️', habitIconCs2, // gaming, CS2
];
const _defaultIcon = '✅';

/// Opens the add form, or the edit form when [habit] is given.
Future<void> showHabitForm(BuildContext context, {Habit? habit}) {
  return showFormSheet<void>(context, (_) => HabitForm(habit: habit));
}

/// Bottom-sheet form for creating or editing a habit.
class HabitForm extends ConsumerStatefulWidget {
  const HabitForm({super.key, this.habit});

  final Habit? habit;

  @override
  ConsumerState<HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends ConsumerState<HabitForm> {
  late final TextEditingController _name;
  late final TextEditingController _icon;
  late ScheduleType _schedule;

  /// True when the CS2 badge chip is the selected icon (the text field stays empty).
  bool _cs2 = false;

  /// Selected weekdays, 1 = Monday ... 7 = Sunday.
  late Set<int> _weekdays;
  bool _nameError = false;
  bool _daysError = false;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _cs2 = h?.icon == habitIconCs2;
    _name = TextEditingController(text: h?.name ?? '');
    _icon = TextEditingController(text: _cs2 ? '' : (h?.icon ?? ''));
    _schedule = h?.scheduleType ?? ScheduleType.daily;
    _weekdays = {...(h?.weekdays ?? const <int>[])};
  }

  @override
  void dispose() {
    _name.dispose();
    _icon.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final isWeekdays = _schedule == ScheduleType.weekdays;
    final days = _weekdays.toList()..sort();
    final nameBad = name.isEmpty;
    final daysBad = isWeekdays && days.isEmpty;
    setState(() {
      _nameError = nameBad;
      _daysError = daysBad;
    });
    if (nameBad || daysBad) return;

    final typedIcon = _icon.text.trim();
    final icon = _cs2 ? habitIconCs2 : (typedIcon.isEmpty ? _defaultIcon : typedIcon);
    final repo = ref.read(habitsRepositoryProvider);
    final habit = widget.habit;
    if (habit == null) {
      await repo.add(
        name: name,
        icon: icon,
        scheduleType: _schedule,
        weekdays: isWeekdays ? days : const [],
      );
    } else {
      await repo.update(
        habit.copyWith(
          name: name,
          icon: icon,
          scheduleType: _schedule,
          weekdays: isWeekdays ? days : const [],
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final habit = widget.habit;
    if (habit == null) return;
    final ok = await confirmDelete(context, habit.name);
    if (!ok) return;
    await ref.read(habitsRepositoryProvider).remove(habit.id);
    if (mounted) Navigator.of(context).pop();
  }

  void _pickEmoji(String emoji) {
    setState(() => _cs2 = false);
    _icon.value = TextEditingValue(text: emoji, selection: TextSelection.collapsed(offset: emoji.length));
  }

  void _pickCs2() {
    setState(() => _cs2 = true);
    _icon.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toString();
    final isEdit = widget.habit != null;
    final isWeekdays = _schedule == ScheduleType.weekdays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(isEdit ? l.habitsEditTitle : l.habitsNewTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l.habitsName,
            errorText: _nameError ? l.habitsNameRequired : null,
          ),
          onChanged: (_) {
            if (_nameError) setState(() => _nameError = false);
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _icon,
          maxLength: 2,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          style: const TextStyle(fontSize: 22),
          decoration: InputDecoration(labelText: l.habitsIcon, hintText: _defaultIcon),
          onChanged: (v) {
            if (_cs2 && v.isNotEmpty) setState(() => _cs2 = false);
          },
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _icon,
          builder: (context, value, _) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final emoji in _iconPicks)
                _EmojiPick(
                  emoji: emoji,
                  selected: emoji == habitIconCs2 ? _cs2 : (!_cs2 && value.text == emoji),
                  accent: palette.accent,
                  accentSoft: palette.accentSoft,
                  outline: scheme.outlineVariant,
                  onTap: emoji == habitIconCs2 ? _pickCs2 : () => _pickEmoji(emoji),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(l.habitsSchedule, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<ScheduleType>(
          segments: [
            ButtonSegment(value: ScheduleType.daily, label: Text(l.habitsDaily)),
            ButtonSegment(value: ScheduleType.weekdays, label: Text(l.habitsWeekdays)),
          ],
          selected: {_schedule},
          onSelectionChanged: (s) => setState(() => _schedule = s.first),
        ),
        if (isWeekdays) ...[
          const SizedBox(height: 16),
          Text(l.habitsDays, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                _WeekdayToggle(
                  // 2024-01-01 was a Monday; only the weekday name is used.
                  label: DateFormat('E', locale).format(DateTime(2024, 1, 1 + i)),
                  selected: _weekdays.contains(i + 1),
                  accent: palette.accent,
                  onAccent: palette.onAccent,
                  outline: scheme.outline,
                  onTap: () => setState(() {
                    final wd = i + 1;
                    _daysError = false;
                    if (!_weekdays.remove(wd)) _weekdays.add(wd);
                  }),
                ),
            ],
          ),
          if (_daysError)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l.habitsPickDay, style: TextStyle(color: scheme.error)),
            ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            if (isEdit)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: _delete,
                child: Text(l.commonDelete),
              ),
            const Spacer(),
            FilledButton(onPressed: _save, child: Text(l.commonSave)),
          ],
        ),
      ],
    );
  }
}

/// Round emoji chip for quick icon picking.
class _EmojiPick extends StatelessWidget {
  const _EmojiPick({
    required this.emoji,
    required this.selected,
    required this.accent,
    required this.accentSoft,
    required this.outline,
    required this.onTap,
  });

  final String emoji;
  final bool selected;
  final Color accent;
  final Color accentSoft;
  final Color outline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? accentSoft : Colors.transparent,
          border: Border.all(color: selected ? accent : outline, width: selected ? 2 : 1),
        ),
        child: HabitIcon(icon: emoji, size: emoji == habitIconCs2 ? 26 : 20),
      ),
    );
  }
}

/// Round Mon…Sun toggle for weekday schedules.
class _WeekdayToggle extends StatelessWidget {
  const _WeekdayToggle({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onAccent,
    required this.outline,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final Color onAccent;
  final Color outline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? accent : Colors.transparent,
          border: Border.all(color: selected ? accent : outline),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected ? onAccent : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
