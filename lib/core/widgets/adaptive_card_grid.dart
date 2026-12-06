import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// Pairs a small set of cards when there is room for their labels.
class AdaptiveCardGrid extends StatelessWidget {
  const AdaptiveCardGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppDimensions.md;
        final minimumWidth =
            MediaQuery.textScalerOf(context).scale(14) / 14 * 132;
        final sideBySide = constraints.maxWidth >= minimumWidth * 2 + gap;
        final columns = sideBySide ? 2 : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (var index = 0; index < children.length; index += columns)
              if (sideBySide && index + 1 < children.length)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: gap,
                    children: [
                      Expanded(child: children[index]),
                      Expanded(child: children[index + 1]),
                    ],
                  ),
                )
              else
                children[index],
          ],
        );
      },
    );
  }
}
