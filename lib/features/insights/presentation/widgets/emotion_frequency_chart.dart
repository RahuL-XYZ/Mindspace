import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../thought_journal/data/models/thought_entry.dart';

/// Horizontal bar breakdown of most frequently recorded emotions.
class EmotionFrequencyChart extends StatelessWidget {
  const EmotionFrequencyChart({super.key, required this.frequencies});

  final Map<ThoughtEmotion, int> frequencies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final sorted = frequencies.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxCount = sorted.isEmpty ? 1 : sorted.first.value;

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Frequent Emotions', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppDimensions.md),
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.lg),
              child: Center(
                child: Text(
                  'No emotion tags recorded in this period.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            )
          else
            ...sorted.map((entry) {
              final ratio = entry.value / maxCount;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        entry.key.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusPill),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 10,
                          backgroundColor:
                              entry.key.color.withValues(alpha: 0.16),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(entry.key.color),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${entry.value}',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
