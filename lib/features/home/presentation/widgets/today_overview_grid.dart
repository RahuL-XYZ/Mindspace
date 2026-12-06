import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/stats_card.dart';
import '../../../habits/providers/habits_provider.dart';
import '../../../habits/providers/sleep_provider.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../thought_journal/providers/thought_provider.dart';

class TodayOverviewGrid extends ConsumerStatefulWidget {
  const TodayOverviewGrid({super.key});

  @override
  ConsumerState<TodayOverviewGrid> createState() => _TodayOverviewGridState();
}

class _TodayOverviewGridState extends ConsumerState<TodayOverviewGrid> {
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final now = DateUtils.dateOnly(DateTime.now());
    final day = _selectedDay ?? now;
    final isToday = DateUtils.isSameDay(day, now);
    final mood = ref
        .watch(moodListProvider)
        .where((entry) => DateUtils.isSameDay(entry.createdAt, day))
        .firstOrNull;
    final thoughts = ref
        .watch(thoughtListProvider)
        .where((entry) => DateUtils.isSameDay(entry.createdAt, day))
        .length;
    final sleeps = ref.watch(sleepListProvider);
    final sleepForDay = sleeps
        .where((entry) => DateUtils.isSameDay(entry.date, day))
        .firstOrNull;
    final sleep = sleepForDay ?? (isToday ? sleeps.firstOrNull : null);
    final habits = ref
        .watch(habitListProvider)
        .where((habit) => habit.isActive);
    final completed = ref
        .watch(habitCompletionsProvider)
        .where(
          (item) => item.isCompleted && DateUtils.isSameDay(item.date, day),
        )
        .map((item) => item.habitId)
        .toSet();
    final done = habits.where((habit) => completed.contains(habit.id)).length;
    final total = habits.length;
    final colors = context.mindspaceColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: isToday
              ? "Today's Activities"
              : AppDateUtils.formatFullDate(day),
          actionLabel: 'Choose date',
          showArrowIcon: false,
          onAction: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: day,
              firstDate: DateTime(2000),
              lastDate: now,
            );
            if (date != null && mounted) setState(() => _selectedDay = date);
          },
        ),
        _WeekStrip(
          selected: day,
          today: now,
          onDateSelected: (date) => setState(() => _selectedDay = date),
        ),
        const SizedBox(height: AppDimensions.md),
        AdaptiveCardGrid(
          children: [
            StatsCard(
              label: isToday ? 'Current mood' : 'Latest mood that day',
              value: mood?.mood.label ?? 'No check-in',
              subtitle: mood == null ? null : 'Intensity ${mood.intensity}/10',
              icon: Icons.mood_outlined,
              onTap: () => context.push('/mood/history'),
            ),
            StatsCard(
              label: isToday ? 'Thoughts today' : 'Thoughts',
              value: '$thoughts',
              icon: Icons.psychology_outlined,
              onTap: () => context.go('/journal'),
            ),
            StatsCard(
              label: 'Sleep',
              value: sleep == null
                  ? 'Log sleep'
                  : '${sleep.duration.toStringAsFixed(1)} h',
              subtitle: sleep != null && sleepForDay == null
                  ? 'Last logged ${AppDateUtils.formatShortDate(sleep.date)}'
                  : null,
              icon: Icons.bedtime_outlined,
              accentColor: colors.accentBlue,
              onTap: () => context.push('/sleep'),
            ),
            StatsCard(
              label: 'Habits completed',
              value: total == 0 ? 'No active habits' : '$done of $total',
              progress: total == 0 ? null : done / total,
              icon: Icons.check_circle_outline_rounded,
              accentColor: colors.success,
              onTap: () => context.push('/habits'),
            ),
          ],
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selected,
    required this.today,
    required this.onDateSelected,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) {
    final start = DateTime(
      selected.year,
      selected.month,
      selected.day - selected.weekday % 7,
    );
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 7 * AppDimensions.minTouchTarget
            ? 7
            : 4;
        final cellWidth = (constraints.maxWidth / columns).floorToDouble();
        return Wrap(
          runSpacing: AppDimensions.xs,
          children: [
            for (var index = 0; index < 7; index++)
              Builder(
                builder: (context) {
                  final date = DateTime(
                    start.year,
                    start.month,
                    start.day + index,
                  );
                  final active = DateUtils.isSameDay(date, selected);
                  final enabled = !date.isAfter(today);
                  return SizedBox(
                    width: cellWidth,
                    child: Semantics(
                      label: AppDateUtils.formatFullDate(date),
                      selected: active,
                      enabled: enabled,
                      button: true,
                      onTap: enabled ? () => onDateSelected(date) : null,
                      child: ExcludeSemantics(
                        child: Material(
                          color: active
                              ? colors.primarySoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusMd,
                            ),
                            onTap: enabled ? () => onDateSelected(date) : null,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppDimensions.sm,
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    AppDateUtils.formatDayShort(date),
                                    style: text.labelSmall,
                                  ),
                                  Text(
                                    '${date.day}',
                                    style: text.titleSmall?.copyWith(
                                      color: enabled
                                          ? colors.textPrimary
                                          : colors.textSecondary,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
