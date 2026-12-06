import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';

class InsightCard extends StatelessWidget {
  const InsightCard({super.key, required this.messages, required this.period});

  final List<String> messages;
  final String period;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    return AppCard(
      variant: AppCardVariant.inner,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Observed Patterns', style: text.titleLarge),
          const SizedBox(height: AppDimensions.xs),
          Text(period, style: text.bodySmall),
          for (final message in messages) ...[
            const SizedBox(height: AppDimensions.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.insights_outlined,
                  size: AppDimensions.iconSm,
                  color: colors.primary,
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(child: Text(message, style: text.bodyMedium)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
