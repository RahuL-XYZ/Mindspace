import 'package:flutter/material.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';

/// Supportive rotating daily affirmation card styled after the reference's
/// lime-gradient "Daily Motivation / Take a 5-min session" card.
class DailyAffirmationCard extends StatefulWidget {
  const DailyAffirmationCard({super.key});

  @override
  State<DailyAffirmationCard> createState() => _DailyAffirmationCardState();
}

class _DailyAffirmationCardState extends State<DailyAffirmationCard> {
  late int _index;

  @override
  void initState() {
    super.initState();
    final dayOfYear =
        DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    _index = dayOfYear % AppStrings.affirmations.length;
  }

  void _nextAffirmation() {
    setState(() {
      _index = (_index + 1) % AppStrings.affirmations.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return AppCard(
      variant: AppCardVariant.limeGradient,
      radius: AppDimensions.radiusLg,
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(AppDimensions.radiusCommon),
            ),
            child: Icon(
              Icons.spa_rounded,
              color: colors.textPrimary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Affirmation',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    '"${AppStrings.affirmations[_index]}"',
                    key: ValueKey(_index),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                      height: 1.38,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          AppCircleIconButton(
            icon: Icons.refresh_rounded,
            size: 40,
            iconSize: 18,
            backgroundColor: colors.inkButton,
            iconColor: colors.inkButtonForeground,
            tooltip: 'Next affirmation',
            onTap: _nextAffirmation,
          ),
        ],
      ),
    );
  }
}
