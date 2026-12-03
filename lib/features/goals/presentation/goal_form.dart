import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/habit_icon.dart';
import '../domain/goal.dart';

/// Opens the add form, or the edit form when [goal] is given.
Future<void> showGoalForm(BuildContext context, {Goal? goal}) {
  return showFormSheet<void>(context, (_) => GoalForm(goal: goal));
}

/// Bottom-sheet form for creating or editing a goal.
class GoalForm extends ConsumerStatefulWidget {
  const GoalForm({super.key, this.goal});

  final Goal? goal;

  @override
  ConsumerState<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<GoalForm> {
  late final TextEditingController _title;
  late final TextEditingController _target;
  late GoalSize _size;
  String? _deadline;
  late GoalMode _mode;

  /// Manual progress, 0..100 in steps of 5.
  late int _manual;
  String? _habitId;
  bool _titleError = false;
  bool _habitError = false;
  bool _targetError = false;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    _title = TextEditingController(text: g?.title ?? '');
    _target = TextEditingController(text: g?.target?.toString() ?? '10');
    _size = g?.size ?? GoalSize.big;
    _deadline = g?.deadline;
    _mode = g?.mode ?? GoalMode.manual;
    _manual = g?.manualProgress ?? 0;
    _habitId = g?.habitId;
  }

  @override
  void dispose() {
    _title.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final current = _deadline == null ? null : fromDateKey(_deadline!);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _deadline = toDateKey(picked));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final isHabit = _mode == GoalMode.habit;
    final target = int.tryParse(_target.text.trim());
    final titleBad = title.isEmpty;
    final habitBad = isHabit && _habitId == null;
    final targetBad = isHabit && (target == null || target < 1);
    setState(() {
      _titleError = titleBad;
      _habitError = habitBad;
      _targetError = targetBad;
    });
    if (titleBad || habitBad || targetBad) return;

    final repo = ref.read(goalsRepositoryProvider);
    final goal = widget.goal;
    if (goal == null) {
      await repo.add(
        title: title,
        size: _size,
        deadline: _deadline,
        mode: _mode,
        manualProgress: _manual,
        habitId: isHabit ? _habitId : null,
        target: isHabit ? target : null,
      );
    } else {
      await repo.update(
        goal.copyWith(
          title: title,
          size: _size,
          deadline: () => _deadline,
          mode: _mode,
          manualProgress: _manual,
          habitId: () => isHabit ? _habitId : null,
          target: () => isHabit ? target : null,
        ),
      );
    }
    // Deadline reminders need the notification permission; asked at point of use,
    // without blocking the save.
    if (_deadline != null) {
      unawaited(ref.read(notificationServiceProvider).requestPermission());
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final goal = widget.goal;
    if (goal == null) return;
    final ok = await confirmDelete(context, goal.title);
    if (!ok) return;
    await ref.read(goalsRepositoryProvider).remove(goal.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final habits = ref.watch(habitsProvider).value ?? const <Habit>[];
    final isEdit = widget.goal != null;
    final deadlineDate = _deadline == null ? null : fromDateKey(_deadline!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(isEdit ? l.goalsEditTitle : l.goalsNewTitle, style: textTheme.titleLarge),
        const SizedBox(height: 16),
        TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l.goalsTitle,
            errorText: _titleError ? l.goalsTitleRequired : null,
          ),
          onChanged: (_) {
            if (_titleError) setState(() => _titleError = false);
          },
        ),
        const SizedBox(height: 16),
        Text(l.goalsSize, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<GoalSize>(
          segments: [
            ButtonSegment(value: GoalSize.big, label: Text(l.goalsSizeBig)),
            ButtonSegment(value: GoalSize.small, label: Text(l.goalsSizeSmall)),
          ],
          selected: {_size},
          onSelectionChanged: (s) => setState(() => _size = s.first),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDeadline,
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(
                  deadlineDate == null
                      ? l.goalsDeadlineOptional
                      : l.goalsDeadline(DateFormat('d MMM y', locale).format(deadlineDate)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (_deadline != null)
              IconButton(
                tooltip: l.goalsNoDeadline,
                icon: Icon(Icons.close_rounded, color: palette.muted),
                onPressed: () => setState(() => _deadline = null),
              ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownMenu<GoalMode>(
          label: Text(l.goalsMode),
          initialSelection: _mode,
          expandedInsets: EdgeInsets.zero,
          dropdownMenuEntries: [
            DropdownMenuEntry(value: GoalMode.manual, label: l.goalsModeManual),
            DropdownMenuEntry(value: GoalMode.milestones, label: l.goalsModeMilestones),
            DropdownMenuEntry(value: GoalMode.habit, label: l.goalsModeHabit),
          ],
          onSelected: (m) {
            if (m != null) setState(() => _mode = m);
          },
        ),
        if (_mode == GoalMode.manual) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(l.goalsManualValue, style: textTheme.titleSmall)),
              Text('$_manual%', style: TextStyle(color: palette.accentText, fontWeight: FontWeight.w800)),
            ],
          ),
          // Default Slider: the active track starts at the left edge and reaches the right edge at 100.
          Slider(
            value: _manual.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (v) => setState(() => _manual = (v / 5).round() * 5),
          ),
        ],
        if (_mode == GoalMode.habit) ...[
          const SizedBox(height: 16),
          if (habits.isEmpty)
            EmptyHint(l.goalsHabitNone)
          else
            DropdownMenu<String>(
              label: Text(l.goalsPickHabit),
              initialSelection: habits.any((h) => h.id == _habitId) ? _habitId : null,
              expandedInsets: EdgeInsets.zero,
              errorText: _habitError ? l.goalsHabitRequired : null,
              dropdownMenuEntries: [
                for (final h in habits) DropdownMenuEntry(value: h.id, label: '${habitIconText(h.icon)} ${h.name}'),
              ],
              onSelected: (id) => setState(() {
                _habitId = id;
                _habitError = false;
              }),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _target,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l.goalsTarget,
              errorText: _targetError ? l.goalsTargetInvalid : null,
            ),
            onChanged: (_) {
              if (_targetError) setState(() => _targetError = false);
            },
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
