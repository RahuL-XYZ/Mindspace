import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../data/models/thought_entry.dart';

class ThoughtCard extends StatelessWidget {
  const ThoughtCard({super.key, required this.entry, required this.onTap});

  final ThoughtEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final intensity = entry.intensityAfter == null
        ? '${entry.intensityBefore}/10'
        : '${entry.intensityBefore}/10 → ${entry.intensityAfter}/10';

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppDimensions.sm,
            runSpacing: AppDimensions.xs,
            children: [
              Text(
                AppDateUtils.formatTime(entry.createdAt),
                style: text.bodySmall,
              ),
              if (entry.hasReflection)
                Text(
                  'Reframed',
                  style: text.labelSmall?.copyWith(color: colors.success),
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            entry.title,
            style: text.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimensions.xs),
          Text(
            entry.thought,
            style: text.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimensions.md),
          Wrap(
            spacing: AppDimensions.md,
            runSpacing: AppDimensions.xs,
            children: [
              Text(entry.trigger.label, style: text.labelSmall),
              Text(entry.emotion.label, style: text.labelSmall),
              Text('Intensity $intensity', style: text.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}
