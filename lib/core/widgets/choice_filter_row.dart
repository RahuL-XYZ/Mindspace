import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// Keeps filter labels legible on narrow screens and at larger text sizes.
class ChoiceFilterRow<T> extends StatelessWidget {
  const ChoiceFilterRow({
    super.key,
    required this.values,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelFor;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Wrap(
        spacing: AppDimensions.sm,
        children: [
          for (final value in values)
            ChoiceChip(
              label: Text(labelFor(value)),
              labelPadding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.xs,
              ),
              selected: value == selected,
              showCheckmark: true,
              onSelected: (_) => onSelected(value),
            ),
        ],
      ),
    );
  }
}
