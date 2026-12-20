import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/data/life_category.dart';
import '../../../day/presentation/widgets/day_actions.dart';
import '../../../day/providers/day_tracking_provider.dart';
import '../../data/habit_progress.dart';
import '../../data/models/habit.dart';
import '../../data/models/habit_completion.dart';
import '../../data/models/habit_schedule.dart';
import '../../providers/habits_provider.dart';
import 'habit_form_screen.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key, this.day, this.category});

  final DateTime? day;
  final LifeCategory? category;

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  late DateTime _day = widget.day ?? AppDateUtils.dateOnly(DateTime.now());
  late LifeCategory? _category = widget.category;

  void _edit([Habit? habit]) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          HabitFormScreen(habit: habit, category: _category, day: _day),
    ),
  );

  Future<void> _chooseDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(1900),
      lastDate: AppDateUtils.dateOnly(DateTime.now()),
    );
    if (mounted && day != null) setState(() => _day = day);
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(habitProgressProvider);
    final dateKey = AppDateUtils.dayKey(_day);
    final habits = progress.habits
        .where(
          (habit) =>
              _category == null ||
              habit.scheduleOn(dateKey).category == _category,
        )
        .toList();
    return Scaffold(
      appBar: MindspaceAppBar(
        title: 'Habit Tracker',
        actions: [
          IconButton(
            tooltip: 'Add Habit',
            icon: const Icon(Icons.add_rounded),
            onPressed: _edit,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Habit'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.xl,
          AppDimensions.lg,
          AppDimensions.xl,
          96,
        ),
        children: [
          SectionHeader(
            title: AppDateUtils.formatFullDate(_day),
            actionLabel: 'Choose date',
            onAction: _chooseDay,
          ),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _category?.name ?? '',
            decoration: const InputDecoration(labelText: 'Life category'),
            items: [
              const DropdownMenuItem(value: '', child: Text('All categories')),
              for (final category in LifeCategory.values)
                DropdownMenuItem(
                  value: category.name,
                  child: Text(category.label),
                ),
            ],
            onChanged: (value) => setState(
              () => _category = value!.isEmpty
                  ? null
                  : LifeCategory.values.byName(value),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          if (habits.isEmpty)
            const EmptyState(
              icon: Icons.check_circle_outline,
              title: 'No habits yet',
              subtitle: 'Add a habit to start tracking.',
            ),
          for (final habit in habits)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.sm),
              child: _HabitTile(
                habit: habit,
                day: _day,
                progress: progress,
                onEdit: () => _edit(habit),
              ),
            ),
          if (habits.isNotEmpty)
            _HabitHistory(progress: progress, date: _day, category: _category),
        ],
      ),
    );
  }
}

class _HabitTile extends ConsumerWidget {
  const _HabitTile({
    required this.habit,
    required this.day,
    required this.progress,
    required this.onEdit,
  });

  final Habit habit;
  final DateTime day;
  final HabitProgress progress;
  final VoidCallback onEdit;

  Future<void> _record(
    BuildContext context,
    WidgetRef ref, {
    bool complete = false,
    double? value,
    HabitDayOverride? status,
  }) => saveTrackingChange(
    context,
    () => ref
        .read(habitCompletionsProvider.notifier)
        .record(
          habit,
          day,
          completed: complete,
          value: value,
          dayOverride: status,
        ),
  );

  Future<void> _log(
    BuildContext context,
    WidgetRef ref,
    HabitDayProgress daily,
  ) async {
    final schedule = daily.schedule;
    final input = await askTrackingValue(
      context,
      label: '${habit.name} (${schedule.unit})',
      initial: daily.value?.toString() ?? '',
      keyboard: const TextInputType.numberWithOptions(decimal: true),
      validate: (text) {
        final value = double.tryParse(text);
        return value == null ||
                !value.isFinite ||
                value < 0 ||
                (schedule.measure == HabitMeasure.percentage && value > 100)
            ? 'Enter a valid value.'
            : null;
      },
    );
    if (input != null && context.mounted) {
      await _record(context, ref, value: double.parse(input));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daily = progress.on(habit, day);
    final status = daily.state;
    final schedule = daily.schedule;
    final streaks = progress.streaks(habit, day);
    final editable = status != HabitDayState.outsideSchedule;
    final binary = schedule.measure == HabitMeasure.check;
    final color = habitColors(context.mindspaceColors)[habit.colorIndex];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: editable && binary
                ? Checkbox(
                    value: status == HabitDayState.completed,
                    onChanged: (value) =>
                        _record(context, ref, complete: value!),
                  )
                : Icon(habitIcons[habit.iconIndex], color: color),
            title: Text(habit.name),
            subtitle: Text(
              '${schedule.category.label} · ${schedule.status == HabitStatus.active ? status.label : schedule.status.name}\n'
              'Current ${streaks.current} · Best ${streaks.best}',
            ),
            trailing: PopupMenuButton<String>(
              tooltip: 'Habit actions',
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit habit')),
                if (editable) ...[
                  const PopupMenuItem(
                    value: 'rest',
                    child: Text('Plan rest day'),
                  ),
                  const PopupMenuItem(value: 'skip', child: Text('Skip day')),
                  const PopupMenuItem(
                    value: 'clear',
                    child: Text('Clear day status'),
                  ),
                ],
                const PopupMenuItem(
                  value: 'remove',
                  child: Text('Remove habit'),
                ),
              ],
              onSelected: (choice) async {
                switch (choice) {
                  case 'edit':
                    onEdit();
                  case 'rest':
                    await _record(context, ref, status: HabitDayOverride.rest);
                  case 'skip':
                    await _record(
                      context,
                      ref,
                      status: HabitDayOverride.skipped,
                    );
                  case 'clear':
                    await _record(
                      context,
                      ref,
                      status: HabitDayOverride.cleared,
                    );
                  case 'remove':
                    final confirmed = await ConfirmDialog.show(
                      context,
                      title: 'Remove habit?',
                      message: 'Delete this habit and its history?',
                      confirmLabel: 'Remove',
                      isDestructive: true,
                    );
                    if (confirmed && context.mounted) {
                      await saveTrackingChange(
                        context,
                        () => ref
                            .read(habitListProvider.notifier)
                            .deleteHabit(habit.id),
                      );
                    }
                }
              },
            ),
          ),
          if (habit.description.isNotEmpty) Text(habit.description),
          if (!binary && editable) ...[
            Text(
              '${daily.value ?? 'Unrecorded'} · ${schedule.maximum ? 'Limit' : 'Target'} ${schedule.target} ${schedule.unit}',
            ),
            if (schedule.metric == null)
              OutlinedButton(
                onPressed: () => _log(context, ref, daily),
                child: const Text('Log progress'),
              )
            else
              Text('From ${schedule.metric!.label}'),
          ],
        ],
      ),
    );
  }
}

class _HabitHistory extends StatelessWidget {
  const _HabitHistory({
    required this.progress,
    required this.date,
    required this.category,
  });

  final HabitProgress progress;
  final DateTime date;
  final LifeCategory? category;

  @override
  Widget build(BuildContext context) {
    final days = [
      for (var offset = 29; offset >= 0; offset--)
        progress.totals(
          AppDateUtils.addDays(date, -offset),
          category: category,
        ),
    ];
    final week = days.skip(23).toList();
    String summary(Iterable<HabitTotals> totals) {
      final eligible = totals.fold(0, (sum, day) => sum + day.eligible);
      final completed = totals.fold(0, (sum, day) => sum + day.completed);
      return eligible == 0
          ? 'No scheduled habits'
          : '$completed of $eligible completed';
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Habit consistency'),
          Text('7 days · ${summary(week)}'),
          Text('30 days · ${summary(days)}'),
          const SizedBox(height: AppDimensions.md),
          Semantics(
            label: [
              for (final (index, day) in week.indexed)
                '${AppDateUtils.formatShortDate(AppDateUtils.addDays(date, index - 6))}: ${summary([day])}',
            ].join('. '),
            child: SizedBox(
              height: 128,
              child: BarChart(
                BarChartData(
                  maxY: 100,
                  titlesData: const FlTitlesData(show: false),
                  gridData: const FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: [
                    for (final (index, day) in week.indexed)
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: (day.fraction ?? 0) * 100,
                            color: context.mindspaceColors.success,
                            width: 16,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
