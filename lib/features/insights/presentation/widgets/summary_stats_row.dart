import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/stats_card.dart';
import '../../providers/insights_provider.dart';

class SummaryStatsRow extends StatelessWidget {
  const SummaryStatsRow({super.key, required this.data});

  final InsightsData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final intensity = data.averageIntensityBefore;
    return AdaptiveCardGrid(
      children: [
        StatsCard(
          compact: true,
          label: 'Thoughts',
          value: '${data.totalThoughts}',
          icon: Icons.psychology_outlined,
        ),
        StatsCard(
          compact: true,
          label: 'Average intensity',
          value: intensity == null ? '—' : '${intensity.toStringAsFixed(1)}/10',
          subtitle: intensity == null
              ? 'No thoughts logged'
              : 'Before reflection',
          icon: Icons.speed_rounded,
          accentColor: colors.accentCoral,
        ),
        StatsCard(
          compact: true,
          label: 'Consistency',
          value: '${data.consistencyPercent}%',
          icon: Icons.calendar_today_outlined,
          accentColor: colors.warning,
        ),
        StatsCard(
          compact: true,
          label: 'Reframed thoughts',
          value: '${data.reframedCount}',
          icon: Icons.auto_awesome_outlined,
          accentColor: colors.accentBlue,
        ),
      ],
    );
  }
}
