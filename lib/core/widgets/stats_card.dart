import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import 'app_card.dart';

class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor,
    this.subtitle,
    this.compact = false,
    this.onTap,
    this.progress,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? accentColor;
  final String? subtitle;
  final bool compact;
  final VoidCallback? onTap;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    return AppCard(
      onTap: onTap,
      padding: compact
          ? const EdgeInsets.fromLTRB(
              AppDimensions.md,
              AppDimensions.sm,
              AppDimensions.md,
              AppDimensions.md,
            )
          : const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: compact ? AppDimensions.iconSm : AppDimensions.iconMd,
            color: accentColor ?? colors.primary,
          ),
          SizedBox(height: compact ? AppDimensions.xs : AppDimensions.sm),
          Text(value, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppDimensions.xs),
          Text(label, style: theme.textTheme.bodySmall),
          if (subtitle != null) ...[
            const SizedBox(height: AppDimensions.xs),
            Text(subtitle!, style: theme.textTheme.labelSmall),
          ],
          if (progress != null) ...[
            const SizedBox(height: AppDimensions.sm),
            LinearProgressIndicator(
              value: progress,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXs),
              minHeight: AppDimensions.xs,
              semanticsLabel: 'Habits completed',
            ),
          ],
        ],
      ),
    );
  }
}
