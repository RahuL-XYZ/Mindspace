import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../life_finance/data/finance_models.dart';
import '../../data/life_analytics.dart';
import '../../providers/life_analytics_provider.dart';

class LifeReportsScreen extends ConsumerStatefulWidget {
  const LifeReportsScreen({super.key});

  @override
  ConsumerState<LifeReportsScreen> createState() => _LifeReportsScreenState();
}

class _LifeReportsScreenState extends ConsumerState<LifeReportsScreen> {
  ReportPeriod _period = ReportPeriod.weekly;
  DateTime? _customStart;
  DateTime? _customEnd;

  @override
  Widget build(BuildContext context) {
    final window = DateRangeWindow.forPeriod(
      _period,
      customStart: _customStart,
      customEnd: _customEnd,
    );
    final report = ref.watch(lifeAnalyticsProvider(window));
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Life reports'),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          Wrap(
            spacing: AppDimensions.sm,
            runSpacing: AppDimensions.xs,
            children: [
              for (final period in ReportPeriod.values)
                ChoiceChip(
                  label: Text(period.label),
                  selected: period == _period,
                  onSelected: (_) async {
                    if (period == ReportPeriod.custom) {
                      final now = DateTime.now();
                      final range = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: now,
                        initialDateRange: DateTimeRange(
                          start: _customStart ?? AppDateUtils.addDays(now, -6),
                          end: _customEnd ?? now,
                        ),
                      );
                      if (range != null && mounted) {
                        setState(() {
                          _period = ReportPeriod.custom;
                          _customStart = range.start;
                          _customEnd = range.end;
                        });
                      }
                    } else {
                      setState(() => _period = period);
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            '${AppDateUtils.formatShortDate(window.start)} – '
            '${AppDateUtils.formatShortDate(window.end)} '
            '(${window.dayCount} ${window.dayCount == 1 ? 'day' : 'days'})',
            style: text.labelLarge?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppDimensions.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Consistency', style: text.titleMedium),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  '${report.daysWithAnyLog} of ${window.dayCount} days recorded '
                  '(${(report.consistencyRatio * 100).round()}%)',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.xs),
                LinearProgressIndicator(
                  value: report.consistencyRatio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: AppDimensions.md),
                Wrap(
                  spacing: AppDimensions.lg,
                  runSpacing: AppDimensions.sm,
                  children: [
                    _StatBadge(
                      label: 'Avg mood',
                      value: report.averageMoodScore == null
                          ? 'No data'
                          : '${report.averageMoodScore!.toStringAsFixed(1)}/5',
                      detail: 'n=${report.moodSampleCount}',
                    ),
                    _StatBadge(
                      label: 'Avg sleep',
                      value: report.averageSleepHours == null
                          ? 'No data'
                          : '${report.averageSleepHours!.toStringAsFixed(1)}h',
                      detail: 'n=${report.sleepSampleCount}',
                    ),
                    _StatBadge(
                      label: 'Avg water',
                      value: report.averageHydrationMl == null
                          ? 'No data'
                          : '${report.averageHydrationMl!.round()} mL',
                      detail: '${report.hydrationDaysLogged}d logged',
                    ),
                    _StatBadge(
                      label: 'Workouts',
                      value: report.workoutCount == 0
                          ? 'None'
                          : '${report.workoutCount} (${report.totalWorkoutMinutes}m)',
                    ),
                    _StatBadge(
                      label: 'Focus & detox',
                      value: report.focusSessionCount == 0
                          ? 'None'
                          : '${report.totalFocusMinutes} min',
                      detail: '${report.focusSessionCount} sessions',
                    ),
                    _StatBadge(
                      label: 'Digital usage',
                      value: report.digitalUsageMinutes == 0
                          ? 'No data'
                          : '${report.digitalUsageMinutes} min',
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (report.nutritionDaysLogged > 0) ...[
            const SizedBox(height: AppDimensions.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nutrition provenance', style: text.titleMedium),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    'Verified: ${report.verifiedCalories} kcal · '
                    'Estimated: ${report.estimatedCalories} kcal '
                    '(${report.nutritionDaysLogged} days logged)',
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Life balance'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: report.accessibleSummary,
                  child: SizedBox(
                    height: 160,
                    child: BarChart(
                      BarChartData(
                        maxY: 1.0,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx < 0 || idx >= report.lifeBalance.length) {
                                  return const SizedBox.shrink();
                                }
                                final label = report
                                    .lifeBalance[idx]
                                    .category
                                    .label
                                    .split(' ')
                                    .first;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    label,
                                    style: text.labelSmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < report.lifeBalance.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: report.lifeBalance[i].hasData
                                      ? report.lifeBalance[i].normalizedScore
                                      : 0.04,
                                  width: 18,
                                  borderRadius: BorderRadius.circular(6),
                                  color: report.lifeBalance[i].hasData
                                      ? colors.primary
                                      : colors.surfaceContainerHighest,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                for (final item in report.lifeBalance)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Expanded(child: Text(item.category.label)),
                        Text(
                          item.hasData
                              ? '${item.activityCount} records'
                              : 'No data',
                          style: text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (report.financeByCurrency.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.lg),
            const SectionHeader(title: 'Finance by currency'),
            for (final summary in report.financeByCurrency.values)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                child: AppCard(
                  child: Text(
                    '${summary.currencyCode}: Net '
                    '${formatMoney(summary.netMinor, summary.currencyCode)} '
                    '(Income ${formatMoney(summary.incomeMinor, summary.currencyCode)}, '
                    'Expenses ${formatMoney(summary.expenseMinor, summary.currencyCode)})',
                  ),
                ),
              ),
          ],
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Optional recommendations'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final rec in report.recommendations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppDimensions.xs),
                    child: Text('• $rec'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.label,
    required this.value,
    this.detail,
  });

  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
        Text(value, style: text.titleSmall),
        if (detail != null)
          Text(detail!, style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
      ],
    );
  }
}
