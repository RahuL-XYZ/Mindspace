import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../data/models/habit.dart';
import '../../providers/habits_provider.dart';

/// Habit Tracker screen with daily check-off, streaks, custom habits, and 7-day chart.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  Future<void> _showAddHabitDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Habit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g., 10-min walk, Read 5 pages',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await ref.read(habitListProvider.notifier).addHabit(controller.text);
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref
        .watch(habitListProvider)
        .where((h) => h.isActive)
        .toList();
    final completions = ref.watch(habitCompletionsProvider);
    final repo = ref.watch(habitRepositoryProvider);
    final theme = Theme.of(context);
    final today = AppDateUtils.dateOnly(DateTime.now());

    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));

    bool isDone(String habitId, DateTime day) {
      return completions.any(
        (c) =>
            c.habitId == habitId &&
            c.isCompleted &&
            AppDateUtils.isSameDay(c.date, day),
      );
    }

    final colors = context.mindspaceColors;
    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: MindspaceAppBar(
          title: 'Habit Tracker',
          actions: [
            IconButton(
              tooltip: 'Add Habit',
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _showAddHabitDialog(context, ref),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddHabitDialog(context, ref),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Habit'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.xl,
              AppDimensions.lg,
              AppDimensions.xl,
              AppDimensions.huge + AppDimensions.xxxl,
            ),
            children: [
              if (habits.isEmpty)
                const EmptyState(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'No habits yet',
                  subtitle:
                      'Add a small daily wellness habit to start tracking.',
                )
              else ...[
                Text("Today's Habits", style: theme.textTheme.titleMedium),
                const SizedBox(height: AppDimensions.sm),
                ...habits.map((Habit habit) {
                  final doneToday = isDone(habit.id, today);
                  final streak = repo.currentStreak(
                    habit.id,
                    referenceDate: today,
                  );
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppDimensions.sm),
                    child: ListTile(
                      leading: Checkbox(
                        value: doneToday,
                        onChanged: (_) => ref
                            .read(habitCompletionsProvider.notifier)
                            .toggle(habit.id, today),
                      ),
                      title: Text(
                        habit.name,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          decoration: doneToday
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        streak > 0
                            ? '$streak day streak'
                            : 'Tap to check off for today',
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove habit',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          final ok = await ConfirmDialog.show(
                            context,
                            title: 'Remove habit?',
                            message: 'Delete "${habit.name}" and its history?',
                            confirmLabel: 'Remove',
                            isDestructive: true,
                          );
                          if (ok && context.mounted) {
                            await ref
                                .read(habitListProvider.notifier)
                                .deleteHabit(habit.id);
                          }
                        },
                      ),
                    ),
                  );
                }),
                const SizedBox(height: AppDimensions.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '7-Day Completion Rate',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppDimensions.md),
                        SizedBox(
                          height: 150,
                          child: BarChart(
                            BarChartData(
                              maxY: 100,
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                horizontalInterval: 25,
                                getDrawingHorizontalLine: (v) => FlLine(
                                  color: theme.dividerColor.withValues(
                                    alpha: 0.4,
                                  ),
                                  strokeWidth: 1,
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 50,
                                    reservedSize: 34,
                                    getTitlesWidget: (v, _) => Text(
                                      '${v.toInt()}%',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, _) {
                                      final idx = v.toInt();
                                      if (idx < 0 || idx >= days.length) {
                                        return const SizedBox.shrink();
                                      }
                                      final d = days[idx];
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          '${d.month}/${d.day}',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: [
                                for (var i = 0; i < days.length; i++)
                                  BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: habits.isEmpty
                                            ? 0
                                            : (habits
                                                          .where(
                                                            (h) => isDone(
                                                              h.id,
                                                              days[i],
                                                            ),
                                                          )
                                                          .length /
                                                      habits.length) *
                                                  100,
                                        color: colors.success,
                                        width: 16,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(6),
                                            ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
