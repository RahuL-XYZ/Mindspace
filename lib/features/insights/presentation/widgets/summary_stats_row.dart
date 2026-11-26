import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/stats_card.dart';
import '../../providers/insights_provider.dart';

/// Top summary metrics for the Insights dashboard.
class SummaryStatsRow extends StatelessWidget {
  const SummaryStatsRow({super.key, required this.data});

  final InsightsData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final avgIntensity = data.averageIntensityBefore == null
        ? '—'
        : data.averageIntensityBefore!.toStringAsFixed(1);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatsCard(
                label: 'Thoughts',
                value: '${data.totalThoughts}',
                icon: Icons.psychology_outlined,
                accentColor: colors.primary,
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: StatsCard(
                label: 'Avg Intensity',
                value: avgIntensity,
                icon: Icons.speed_rounded,
                accentColor: colors.accentCoral,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.md),
        Row(
          children: [
            Expanded(
              child: StatsCard(
                label: 'Consistency',
                value: '${data.consistencyPercent}%',
                icon: Icons.calendar_today_rounded,
                accentColor: colors.secondary,
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: StatsCard(
                label: 'Reframed',
                value: '${data.reframedCount}',
                icon: Icons.auto_awesome_outlined,
                accentColor: colors.accentBlue,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
