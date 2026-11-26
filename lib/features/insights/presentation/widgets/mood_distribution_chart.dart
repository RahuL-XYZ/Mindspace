import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../mood/data/models/mood_entry.dart';

/// Donut chart styled after the reference's "Emotional Check-ins" card
/// with color-coded vertical bar legend items on the left and thick ring on the right.
class MoodDistributionChart extends StatelessWidget {
  const MoodDistributionChart({super.key, required this.distribution});

  final Map<MoodLevel, int> distribution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final total = distribution.values.fold<int>(0, (a, b) => a + b);

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mood Distribution', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppDimensions.md),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.xl),
              child: Center(
                child: Text(
                  'No mood check-ins in this period.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: MoodLevel.values.reversed.map((mood) {
                      final count = distribution[mood] ?? 0;
                      final pct = total > 0 ? ((count / total) * 100).round() : 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Container(
                              width: 4,
                              height: 22,
                              decoration: BoxDecoration(
                                color: mood.color,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${mood.label} ($pct%)',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '$count check-ins',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                SizedBox(
                  width: 140,
                  height: 140,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 38,
                      sectionsSpace: 3,
                      sections: MoodLevel.values
                          .where((m) => (distribution[m] ?? 0) > 0)
                          .map((mood) {
                        final count = distribution[mood] ?? 0;
                        return PieChartSectionData(
                          value: count.toDouble(),
                          color: mood.color,
                          title: '',
                          radius: 26,
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
