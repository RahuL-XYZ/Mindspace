import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/wellness_illustration.dart';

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
    final now = DateTime.now();
    final dayOfYear = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(now.year)).inDays;
    _index = dayOfYear % AppStrings.affirmations.length;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    return AppCard(
      variant: AppCardVariant.accent,
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.lg,
        AppDimensions.sm,
        AppDimensions.lg,
        AppDimensions.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Daily affirmation',
                  style: text.labelLarge?.copyWith(color: colors.primary),
                ),
              ),
              IconButton(
                tooltip: 'Next affirmation',
                onPressed: () => setState(
                  () => _index = (_index + 1) % AppStrings.affirmations.length,
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: AppDimensions.iconSm,
                ),
              ),
            ],
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final showArtwork =
                  constraints.maxWidth >=
                  MediaQuery.textScalerOf(context).scale(14) * 16;
              return Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppDimensions.transition(context),
                      layoutBuilder: (current, previous) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        AppStrings.affirmations[_index],
                        key: ValueKey(_index),
                        style: text.displaySmall,
                      ),
                    ),
                  ),
                  if (showArtwork) ...[
                    const SizedBox(width: AppDimensions.md),
                    WellnessIllustration(
                      motif: WellnessMotif.sprig,
                      color: colors.primary.withValues(alpha: 0.75),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppDimensions.xs),
          FilledButton.icon(
            onPressed: () => context.push('/exercises/breathing'),
            icon: const Icon(Icons.air_rounded, size: AppDimensions.iconSm),
            label: const Text('Start breathing'),
          ),
        ],
      ),
    );
  }
}
