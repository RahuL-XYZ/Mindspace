import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/frequency_bar.dart';
import '../../providers/insights_provider.dart';

class TriggerFrequencyChart extends StatelessWidget {
  const TriggerFrequencyChart({super.key, required this.stats});

  final List<TriggerIntensityStat> stats;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final top = stats.where((item) => item.count > 0).take(6).toList();
    final maxCount = top.fold(
      1,
      (max, stat) => max < stat.count ? stat.count : max,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Trigger Analytics', style: text.titleLarge),
          const SizedBox(height: AppDimensions.sm),
          Text(
            top.isEmpty
                ? 'Record a thought to see recurring triggers here.'
                : 'Entries and average intensity before and after reflection',
            style: text.bodySmall,
          ),
          for (final stat in top)
            FrequencyBar(
              label: stat.trigger.label,
              count: stat.count,
              maximum: maxCount,
              color: colors.primary,
              detail:
                  'Before ${stat.avgBefore.toStringAsFixed(1)}/10 · After ${stat.avgAfter == null ? '—' : '${stat.avgAfter!.toStringAsFixed(1)}/10'}',
            ),
        ],
      ),
    );
  }
}
