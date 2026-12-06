import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/frequency_bar.dart';
import '../../../thought_journal/data/models/thought_entry.dart';

class EmotionFrequencyChart extends StatelessWidget {
  const EmotionFrequencyChart({super.key, required this.frequencies});

  final Map<ThoughtEmotion, int> frequencies;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sorted =
        frequencies.entries.where((entry) => entry.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Frequent Emotions', style: text.titleLarge),
          if (sorted.isEmpty) ...[
            const SizedBox(height: AppDimensions.sm),
            Text(
              'No emotion tags recorded in this period.',
              style: text.bodyMedium,
            ),
          ] else
            for (final entry in sorted)
              FrequencyBar(
                label: entry.key.label,
                count: entry.value,
                maximum: sorted.first.value,
                color: entry.key.color,
              ),
        ],
      ),
    );
  }
}
