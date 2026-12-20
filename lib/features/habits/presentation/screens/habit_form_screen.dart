import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../day/data/life_category.dart';
import '../../../day/presentation/widgets/day_actions.dart';
import '../../data/models/habit.dart';
import '../../data/models/habit_schedule.dart';
import '../../providers/habits_provider.dart';

const habitIcons = [
  Icons.check_circle_outline,
  Icons.favorite_outline,
  Icons.spa_outlined,
  Icons.water_drop_outlined,
  Icons.directions_walk_outlined,
  Icons.auto_stories_outlined,
  Icons.timer_outlined,
];

List<Color> habitColors(MindspaceColors colors) => [
  colors.primary,
  colors.accentBlue,
  colors.accentCoral,
  colors.accentOchre,
];

class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({
    super.key,
    this.habit,
    this.category,
    required this.day,
  });

  final Habit? habit;
  final LifeCategory? category;
  final DateTime day;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _form = GlobalKey<FormState>();
  final _today = AppDateUtils.dateOnly(DateTime.now());
  late final _savedSchedule = widget.habit?.scheduleOn(
    AppDateUtils.dayKey(_today),
  );
  late String _name = widget.habit?.name ?? '';
  late String _description = widget.habit?.description ?? '';
  late String _notes = widget.habit?.notes ?? '';
  late int _icon = widget.habit?.iconIndex ?? 0;
  late int _color = widget.habit?.colorIndex ?? 0;
  late TimeOfDay? _reminder = widget.habit?.reminderMinute == null
      ? null
      : TimeOfDay(
          hour: widget.habit!.reminderMinute! ~/ 60,
          minute: widget.habit!.reminderMinute! % 60,
        );
  late LifeCategory _category =
      _savedSchedule?.category ?? widget.category ?? LifeCategory.physical;
  late HabitMeasure _measure = _savedSchedule?.measure ?? HabitMeasure.check;
  late HabitStatus _status = _savedSchedule?.status ?? HabitStatus.active;
  late HabitMetric? _metric = _savedSchedule?.metric;
  late bool _maximum = _savedSchedule?.maximum ?? false;
  late String _target = (_savedSchedule?.target ?? 1).toString();
  late String _unit = _savedSchedule?.unit ?? '';
  late DateTime _start =
      AppDateUtils.parseDay(_savedSchedule?.startDay) ?? widget.day;
  late DateTime? _end = AppDateUtils.parseDay(_savedSchedule?.endDay);
  late final Set<int> _weekdays = {
    ...(_savedSchedule?.weekdays ?? {1, 2, 3, 4, 5, 6, 7}),
  };
  bool _saving = false;
  bool _scheduleError = false;

  Future<void> _date({required bool end}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: end ? _end ?? _start : _start,
      firstDate: end ? _start : DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (end) {
        _end = picked;
      } else {
        _start = picked;
        if (_end?.isBefore(picked) ?? false) _end = null;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _scheduleError = _weekdays.isEmpty);
    if (!_form.currentState!.validate() || _scheduleError) return;
    final previous = widget.habit;
    final todayKey = AppDateUtils.dayKey(_today);
    final start = AppDateUtils.dayKey(_start);
    final effective = previous == null ? start : todayKey;
    final schedule = HabitSchedule(
      effectiveDay: effective,
      startDay: start,
      endDay: _end == null ? null : AppDateUtils.dayKey(_end!),
      category: _category,
      weekdays: Set.unmodifiable(_weekdays),
      measure: _measure,
      target: _measure == HabitMeasure.check ? 1 : double.parse(_target),
      unit:
          _metric?.unit ??
          (_measure == HabitMeasure.check
              ? ''
              : (_unit.trim().isEmpty ? _measure.unit : _unit.trim())),
      maximum: _measure != HabitMeasure.check && _maximum,
      metric: _metric,
      status: _status,
    );
    final habit = Habit(
      id: previous?.id ?? const Uuid().v4(),
      name: _name.trim(),
      isActive: previous?.isActive ?? true,
      createdAt: previous?.createdAt ?? DateTime.now(),
      schedules: [
        for (final prior in previous?.schedules ?? <HabitSchedule>[])
          if (prior.effectiveDay.compareTo(effective) < 0) prior,
        schedule,
      ],
      description: _description.trim(),
      notes: _notes.trim(),
      iconIndex: _icon,
      colorIndex: _color,
      reminderMinute: _reminder == null
          ? null
          : _reminder!.hour * 60 + _reminder!.minute,
    );
    setState(() => _saving = true);
    final saved = await saveTrackingChange(
      context,
      () => ref.read(habitListProvider.notifier).save(habit),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = habitColors(context.mindspaceColors);
    return Scaffold(
      appBar: MindspaceAppBar(
        title: widget.habit == null ? 'New Habit' : 'Edit habit',
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save habit'),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: AppDimensions.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(labelText: 'Habit name'),
                maxLength: 80,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a habit name.'
                    : null,
                onChanged: (value) => _name = value,
              ),
              const SizedBox(height: AppDimensions.sm),
              DropdownButtonFormField<LifeCategory>(
                isExpanded: true,
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Life category'),
                items: [
                  for (final item in LifeCategory.values)
                    DropdownMenuItem(value: item, child: Text(item.label)),
                ],
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: AppDimensions.md),
              DropdownButtonFormField<HabitMeasure>(
                key: ValueKey(_measure),
                initialValue: _measure,
                decoration: const InputDecoration(labelText: 'Measurement'),
                items: [
                  for (final item in HabitMeasure.values)
                    DropdownMenuItem(value: item, child: Text(item.label)),
                ],
                onChanged: _metric == null
                    ? (value) => setState(() {
                        _measure = value!;
                        _unit = '';
                      })
                    : null,
              ),
              const SizedBox(height: AppDimensions.md),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _metric?.name ?? '',
                decoration: const InputDecoration(labelText: 'Progress source'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Manual entry'),
                  ),
                  for (final metric in HabitMetric.values)
                    DropdownMenuItem(
                      value: metric.name,
                      child: Text(metric.label),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _metric = value!.isEmpty
                      ? null
                      : HabitMetric.values.byName(value);
                  if (_metric != null) _measure = HabitMeasure.custom;
                }),
              ),
              if (_measure != HabitMeasure.check) ...[
                const SizedBox(height: AppDimensions.md),
                TextFormField(
                  initialValue: _target,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: _maximum ? 'Maximum' : 'Target',
                  ),
                  onChanged: (value) => _target = value,
                  validator: (value) {
                    final number = double.tryParse(value ?? '');
                    return number == null ||
                            !number.isFinite ||
                            number < 0 ||
                            (!_maximum && number == 0) ||
                            (_measure == HabitMeasure.percentage &&
                                number > 100)
                        ? 'Enter a valid ${_maximum ? 'limit' : 'target'}.'
                        : null;
                  },
                ),
                const SizedBox(height: AppDimensions.sm),
                if (_metric == null && _measure == HabitMeasure.custom)
                  TextFormField(
                    initialValue: _unit,
                    decoration: const InputDecoration(labelText: 'Unit'),
                    maxLength: 24,
                    onChanged: (value) => _unit = value,
                  )
                else
                  Text('Unit: ${_metric?.unit ?? _measure.unit}'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Stay at or below the limit'),
                  value: _maximum,
                  onChanged: (value) => setState(() => _maximum = value),
                ),
              ],
              const SizedBox(height: AppDimensions.md),
              Text(
                'Scheduled days',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Wrap(
                spacing: AppDimensions.sm,
                children: [
                  for (var weekday = 1; weekday <= 7; weekday++)
                    FilterChip(
                      label: Text(
                        AppDateUtils.formatDayShort(DateTime(2024, 1, weekday)),
                      ),
                      selected: _weekdays.contains(weekday),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _weekdays.add(weekday);
                        } else {
                          _weekdays.remove(weekday);
                        }
                      }),
                    ),
                ],
              ),
              if (_scheduleError)
                Text(
                  'Choose at least one day.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ListTile(
                title: const Text('Starts'),
                subtitle: Text(AppDateUtils.formatShortDate(_start)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () => _date(end: false),
              ),
              ListTile(
                title: const Text('Ends'),
                subtitle: Text(
                  _end == null
                      ? 'No end date'
                      : AppDateUtils.formatShortDate(_end!),
                ),
                trailing: _end == null
                    ? const Icon(Icons.event_outlined)
                    : IconButton(
                        tooltip: 'Clear end date',
                        onPressed: () => setState(() => _end = null),
                        icon: const Icon(Icons.close),
                      ),
                onTap: () => _date(end: true),
              ),
              DropdownButtonFormField<HabitStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: [
                  for (final item in HabitStatus.values)
                    DropdownMenuItem(value: item, child: Text(item.name)),
                ],
                onChanged: (value) => setState(() => _status = value!),
              ),
              const SizedBox(height: AppDimensions.md),
              TextFormField(
                initialValue: _description,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
                maxLength: 160,
                onChanged: (value) => _description = value,
              ),
              TextFormField(
                initialValue: _notes,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
                maxLength: 500,
                maxLines: 2,
                onChanged: (value) => _notes = value,
              ),
              Wrap(
                spacing: AppDimensions.sm,
                children: [
                  for (final (index, icon) in habitIcons.indexed)
                    IconButton(
                      tooltip: [
                        'Check',
                        'Health',
                        'Calm',
                        'Water',
                        'Activity',
                        'Reading',
                        'Time',
                      ][index],
                      isSelected: _icon == index,
                      icon: Icon(icon),
                      selectedIcon: Icon(icon, color: colors[_color]),
                      style: _icon == index
                          ? IconButton.styleFrom(
                              backgroundColor:
                                  context.mindspaceColors.primarySoft,
                            )
                          : null,
                      onPressed: () => setState(() => _icon = index),
                    ),
                ],
              ),
              Wrap(
                spacing: AppDimensions.sm,
                children: [
                  for (final (index, color) in colors.indexed)
                    ChoiceChip(
                      label: Text(['Green', 'Blue', 'Coral', 'Ochre'][index]),
                      avatar: Icon(Icons.circle, color: color),
                      selected: _color == index,
                      onSelected: (_) => setState(() => _color = index),
                    ),
                ],
              ),
              ListTile(
                title: const Text('Preferred reminder time'),
                subtitle: Text(
                  _reminder == null
                      ? 'Optional · Delivery is not scheduled'
                      : _reminder!.format(context),
                ),
                trailing: _reminder == null
                    ? const Icon(Icons.schedule)
                    : IconButton(
                        tooltip: 'Clear reminder time',
                        onPressed: () => setState(() => _reminder = null),
                        icon: const Icon(Icons.close),
                      ),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime:
                        _reminder ?? const TimeOfDay(hour: 9, minute: 0),
                  );
                  if (mounted && time != null) setState(() => _reminder = time);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
