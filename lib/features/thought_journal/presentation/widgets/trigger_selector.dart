import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/thought_entry.dart';

/// Chip-based selector for the 8 [TriggerCategory] options.
class TriggerSelector extends StatelessWidget {
  const TriggerSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final TriggerCategory selected;
  final ValueChanged<TriggerCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: AppDimensions.sm,
      runSpacing: AppDimensions.sm,
      children: TriggerCategory.values.map((trigger) {
        final isSelected = trigger == selected;
        return ChoiceChip(
          avatar: Icon(
            trigger.icon,
            size: 16,
            color: isSelected ? theme.colorScheme.primary : null,
          ),
          label: Text(trigger.label),
          selected: isSelected,
          onSelected: (_) => onSelected(trigger),
        );
      }).toList(),
    );
  }
}
