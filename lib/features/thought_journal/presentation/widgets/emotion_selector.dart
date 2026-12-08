import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/thought_entry.dart';

/// Color-coded chip selector for [ThoughtEmotion].
class EmotionSelector extends StatelessWidget {
  const EmotionSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ThoughtEmotion selected;
  final ValueChanged<ThoughtEmotion> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppDimensions.sm,
      runSpacing: AppDimensions.sm,
      children: ThoughtEmotion.values.map((emotion) {
        final isSelected = emotion == selected;
        return ChoiceChip(
          label: Text(emotion.label),
          selected: isSelected,
          selectedColor: emotion.color.withValues(alpha: 0.22),
          side: isSelected
              ? BorderSide(color: emotion.color, width: 1.5)
              : null,
          onSelected: (_) => onSelected(emotion),
        );
      }).toList(),
    );
  }
}
