import 'package:flutter/material.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../providers/insights_provider.dart';

/// Filter chip row for selecting the analytics date range.
class DateRangeSelector extends StatelessWidget {
  const DateRangeSelector({
    super.key,
    required this.selected,
    required this.onSelected,
    this.customRange,
  });

  final InsightsRange selected;
  final ValueChanged<InsightsRange> onSelected;
  final DateTimeRange? customRange;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: InsightsRange.values.map((range) {
          final isSelected = selected == range;
          var label = range.label;
          if (range == InsightsRange.custom &&
              isSelected &&
              customRange != null) {
            label =
                '${customRange!.start.month}/${customRange!.start.day} - ${customRange!.end.month}/${customRange!.end.day}';
          }
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ChoiceChip(
              label: Text(label),
              selected: isSelected,
              onSelected: (_) => onSelected(range),
            ),
          );
        }).toList(),
      ),
    );
  }
}
