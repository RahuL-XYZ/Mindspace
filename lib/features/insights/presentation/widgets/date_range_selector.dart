import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/choice_filter_row.dart';
import '../../providers/insights_provider.dart';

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
    final custom = customRange;
    final format = DateFormat.Md();
    return ChoiceFilterRow(
      values: InsightsRange.values,
      selected: selected,
      labelFor: (range) =>
          range == InsightsRange.custom && range == selected && custom != null
          ? '${format.format(custom.start)} – ${format.format(custom.end)}'
          : range.label,
      onSelected: onSelected,
    );
  }
}
