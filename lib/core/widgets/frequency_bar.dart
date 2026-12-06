import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// A count and proportion with the category name available as text.
class FrequencyBar extends StatelessWidget {
  const FrequencyBar({
    super.key,
    required this.label,
    required this.count,
    required this.maximum,
    required this.color,
    this.detail,
  });

  final String label;
  final int count;
  final int maximum;
  final Color color;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: text.bodyMedium)),
              const SizedBox(width: AppDimensions.sm),
              Text('$count', style: text.labelLarge),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: count / maximum,
              minHeight: 6,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXs),
              color: color,
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: AppDimensions.xs),
            Text(detail!, style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}
