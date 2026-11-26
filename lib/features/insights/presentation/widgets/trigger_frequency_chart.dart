import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../providers/insights_provider.dart';

/// Trigger frequency bar chart and before/after intensity comparison.
class TriggerFrequencyChart extends StatelessWidget {
  const TriggerFrequencyChart({super.key, required this.stats});

  final List<TriggerIntensityStat> stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final topStats = stats.take(6).toList();
    final maxCount = topStats.isEmpty
        ? 1.0
        : topStats.map((s) => s.count).reduce((a, b) => a > b ? a : b).toDouble();

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Trigger Analytics', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppDimensions.md),
          if (topStats.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.lg),
              child: Center(
                child: Text(
                  'Record thought entries to see recurring triggers.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 165,
              child: BarChart(
                BarChartData(
                  maxY: maxCount + 1,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: colors.border.withValues(alpha: 0.7),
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
                        interval: 1,
                        reservedSize: 24,
                        getTitlesWidget: (val, _) {
                          if (val % 1 != 0) return const SizedBox.shrink();
                          return Text(
                            '${val.toInt()}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= topStats.length) {
                            return const SizedBox.shrink();
                          }
                          final label =
                              topStats[idx].trigger.label.split(' ').first;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              label,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < topStats.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: topStats[i].count.toDouble(),
                            color: i.isEven ? colors.primary : colors.secondary,
                            width: 20,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'Average Intensity (Before → After Reflection)',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            ...topStats.map((stat) {
              final before = stat.avgBefore.toStringAsFixed(1);
              final after = stat.avgAfter?.toStringAsFixed(1) ?? '—';
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      stat.trigger.icon,
                      size: 16,
                      color: colors.primary,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: Text(
                        stat.trigger.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '$before → $after',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
