import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/app_card.dart';

class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid({super.key, required this.day});

  final String day;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    return AdaptiveCardGrid(
      children: [
        _ActionCard(
          icon: Icons.bolt_outlined,
          label: 'Capture Thought',
          accent: colors.accentOchre,
          subtitle: 'Make a quick note',
          onTap: () => context.push('/journal/quick?day=$day'),
        ),
        _ActionCard(
          icon: Icons.edit_note_outlined,
          label: 'Write Journal',
          accent: colors.accentCoral,
          subtitle: 'Reflect on your day',
          onTap: () => context.push('/journal/daily/new?day=$day'),
        ),
        _ActionCard(
          icon: Icons.air_rounded,
          label: 'Breathe',
          accent: colors.accentBlue,
          subtitle: 'Explore calm exercises',
          onTap: () => context.push('/exercises'),
        ),
        _ActionCard(
          icon: Icons.bar_chart_rounded,
          label: 'View Progress',
          accent: colors.primary,
          subtitle: 'See moods and patterns',
          onTap: () => context.go('/insights'),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.accent,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: AppDimensions.iconMd),
          const SizedBox(height: AppDimensions.sm),
          Text(label, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppDimensions.xs),
          Text(subtitle, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
