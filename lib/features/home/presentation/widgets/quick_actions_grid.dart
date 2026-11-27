import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';

/// Reference-styled Actions grid with pastel rounded-square icon badges.
class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppDimensions.md,
      crossAxisSpacing: AppDimensions.md,
      childAspectRatio: 1.38,
      children: [
        _ActionCard(
          icon: Icons.bolt_rounded,
          label: 'Capture Thought',
          subtitle: 'Quick note',
          badgeColor: colors.primary,
          onTap: () => context.push('/journal/quick'),
        ),
        _ActionCard(
          icon: Icons.menu_book_rounded,
          label: 'Write Journal',
          subtitle: 'Daily reflection',
          badgeColor: colors.accentCoral,
          onTap: () => context.push('/journal/daily/new'),
        ),
        _ActionCard(
          icon: Icons.self_improvement_rounded,
          label: 'Breathe',
          subtitle: 'Calm exercises',
          badgeColor: colors.accentBlue,
          onTap: () => context.go('/exercises'),
        ),
        _ActionCard(
          icon: Icons.insights_rounded,
          label: 'View Progress',
          subtitle: 'Mood & triggers',
          badgeColor: colors.secondary,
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
    required this.subtitle,
    required this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return AppCard(
      onTap: onTap,
      radius: AppDimensions.radiusLg,
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -12,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeColor.withValues(alpha: 0.14),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusCommon),
                ),
                child: Icon(
                  icon,
                  color: AppColors.textPrimaryLight,
                  size: 20,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
