import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/insights_provider.dart';
import '../widgets/date_range_selector.dart';
import '../widgets/emotion_frequency_chart.dart';
import '../widgets/insight_card.dart';
import '../widgets/mood_distribution_chart.dart';
import '../widgets/mood_trend_chart.dart';
import '../widgets/summary_stats_row.dart';
import '../widgets/trigger_frequency_chart.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  Future<void> _onRangeSelected(
    BuildContext context,
    WidgetRef ref,
    InsightsRange range,
  ) async {
    if (range == InsightsRange.custom) {
      final existing = ref.read(customInsightsRangeProvider);
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: now,
        initialDateRange:
            existing ??
            DateTimeRange(
              start: now.subtract(const Duration(days: 14)),
              end: now,
            ),
      );
      if (picked != null && context.mounted) {
        ref.read(customInsightsRangeProvider.notifier).state = picked;
        ref.read(insightsRangeProvider.notifier).state = InsightsRange.custom;
      }
      return;
    }
    ref.read(insightsRangeProvider.notifier).state = range;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedRange = ref.watch(insightsRangeProvider);
    final customRange = ref.watch(customInsightsRangeProvider);
    final data = ref.watch(insightsDataProvider);
    final theme = Theme.of(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final begin = selectedRange == InsightsRange.custom
        ? customRange?.start
        : selectedRange.days == null
        ? null
        : today.subtract(Duration(days: selectedRange.days! - 1));
    final end = selectedRange == InsightsRange.custom
        ? customRange?.end ?? today
        : today;
    final period = begin == null
        ? selectedRange.label
        : '${AppDateUtils.formatShortDate(begin)} – ${AppDateUtils.formatShortDate(end)}';
    final colors = context.mindspaceColors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppDimensions.pagePadding,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Insights',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                AppCircleIconButton(
                  icon: Icons.assessment_outlined,
                  size: 40,
                  tooltip: 'Life Reports',
                  onTap: () => context.push('/insights/reports'),
                ),
                const SizedBox(width: AppDimensions.sm),
                AppCircleIconButton(
                  icon: Icons.bedtime_outlined,
                  size: 40,
                  tooltip: 'Sleep Tracker',
                  onTap: () => context.push('/sleep'),
                ),
                const SizedBox(width: AppDimensions.sm),
                AppCircleIconButton(
                  icon: Icons.check_circle_outline_rounded,
                  size: 40,
                  tooltip: 'Habit Tracker',
                  onTap: () => context.push('/habits'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Life Calendar'),
              onPressed: () => context.push('/calendar'),
            ),
            DateRangeSelector(
              selected: selectedRange,
              customRange: customRange,
              onSelected: (range) => _onRangeSelected(context, ref, range),
            ),
            const SizedBox(height: AppDimensions.lg),
            if (!data.hasAnyData)
              const Padding(
                padding: EdgeInsets.only(top: AppDimensions.xxl),
                child: EmptyState(
                  icon: Icons.insights_rounded,
                  title: 'No insights for this period',
                  subtitle: 'Record moods, thoughts, journals, or sleep to see patterns in your data.',
                ),
              )
            else ...[
              SummaryStatsRow(data: data),
              const SizedBox(height: AppDimensions.lg),
              if (data.insightMessages.isNotEmpty) ...[
                InsightCard(messages: data.insightMessages, period: period),
                const SizedBox(height: AppDimensions.lg),
              ],
              MoodDistributionChart(distribution: data.moodDistribution),
              const SizedBox(height: AppDimensions.lg),
              MoodTrendChart(points: data.moodTrend),
              const SizedBox(height: AppDimensions.lg),
              EmotionFrequencyChart(frequencies: data.emotionFrequencies),
              const SizedBox(height: AppDimensions.lg),
              TriggerFrequencyChart(stats: data.triggerStats),
              const SizedBox(height: AppDimensions.lg),
              AppCard(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sleep & Habits', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      data.averageSleepHours != null
                          ? 'Average sleep: ${data.averageSleepHours!.toStringAsFixed(1)} hrs • Quality: ${data.averageSleepQuality!.toStringAsFixed(1)}/5'
                          : 'No sleep entries in this period yet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Wrap(
                      spacing: AppDimensions.sm,
                      runSpacing: AppDimensions.sm,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => context.push('/sleep'),
                          icon: Icon(
                            Icons.bedtime_outlined,
                            size: 18,
                            color: colors.accentBlue,
                          ),
                          label: const Text('Sleep Tracker'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/habits'),
                          icon: Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                            color: colors.secondary,
                          ),
                          label: const Text('Habit Tracker'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
