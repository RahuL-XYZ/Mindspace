import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/stats_card.dart';
import '../../../day/data/life_day.dart';
import '../../../day/presentation/widgets/day_actions.dart';
import '../../../day/providers/day_tracking_provider.dart';
import '../../../day/providers/life_day_provider.dart';

class TodayOverviewGrid extends ConsumerStatefulWidget {
  const TodayOverviewGrid({super.key, required this.date});

  final DateTime date;

  @override
  ConsumerState<TodayOverviewGrid> createState() => _TodayOverviewGridState();
}

class _TodayOverviewGridState extends ConsumerState<TodayOverviewGrid> {
  bool _loggingWater = false;

  @override
  Widget build(BuildContext context) {
    final key = AppDateUtils.dayKey(widget.date);
    final isToday = AppDateUtils.isSameDay(widget.date, DateTime.now());
    final records = ref.watch(dayRecordsProvider(key));
    final daily = ref.watch(lifeDayProvider(key));
    final progress = ref.watch(habitProgressProvider).totals(widget.date);
    final mood = records.moods.firstOrNull;
    final sleep = records.sleep.firstOrNull;
    final colors = context.mindspaceColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              label: 'Habits completed',
              value: progress.fraction == null
                  ? 'None scheduled'
                  : '${(progress.fraction! * 100).round()}%',
              subtitle: progress.eligible == 0
                  ? null
                  : '${progress.completed} of ${progress.eligible} · ${progress.unknown} unrecorded',
              progress: progress.fraction,
              icon: Icons.check_circle_outline,
              accentColor: colors.success,
              onTap: () => context.push('/habits?day=$key'),
            ),
            StatsCard(
              label: 'Sleep',
              value: sleep == null
                  ? 'Unrecorded'
                  : '${sleep.duration.toStringAsFixed(1)} h',
              icon: Icons.bedtime_outlined,
              accentColor: colors.accentBlue,
              onTap: () => context.push(
                '/sleep?day=$key${sleep == null ? '' : '&id=${sleep.id}'}',
              ),
            ),
            StatsCard(
              label: 'Water',
              value: daily.waterMl == null
                  ? 'Unrecorded'
                  : '${daily.waterMl} mL',
              icon: Icons.water_drop_outlined,
              accentColor: colors.accentBlue,
              onTap: () => logWater(context, ref, key),
            ),
            for (final (metric, icon) in [
              (DayMetric.energy, Icons.bolt_outlined),
              (DayMetric.activity, Icons.directions_walk_outlined),
              (DayMetric.focus, Icons.timer_outlined),
              (DayMetric.screenTime, Icons.phone_android_rounded),
            ])
              StatsCard(
                label: metric.label,
                value: daily.metrics[metric] == null
                    ? 'Unrecorded'
                    : '${daily.metrics[metric]} ${metric.unit}',
                icon: icon,
                onTap: () => logDayMetric(context, ref, key, metric),
              ),
            StatsCard(
              label: 'Thoughts',
              value: '${records.thoughts.length}',
              icon: Icons.psychology_outlined,
              onTap: () => context.push('/calendar?day=$key'),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Wrap(
          spacing: AppDimensions.sm,
          children: [
            for (final ml in [250, 500])
              ActionChip(
                label: Text('Add $ml mL water'),
                onPressed: _loggingWater
                    ? null
                    : () async {
                        setState(() => _loggingWater = true);
                        final saved = await addWater(context, ref, key, ml);
                        if (!mounted) return;
                        setState(() => _loggingWater = false);
                        if (saved) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added $ml mL water')),
                          );
                        }
                      },
              ),
          ],
        ),
      ],
    );
  }
}

class WeekStrip extends StatelessWidget {
  const WeekStrip({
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
