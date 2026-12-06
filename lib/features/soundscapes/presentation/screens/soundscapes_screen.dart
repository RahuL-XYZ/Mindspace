import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/choice_filter_row.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../data/models/soundscape.dart';
import '../../providers/soundscapes_provider.dart';
import '../widgets/soundscape_card.dart';

/// Soundscape library screen with category filters and a responsive 2-column grid.
class SoundscapesScreen extends ConsumerWidget {
  const SoundscapesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(soundscapesProvider);
    final notifier = ref.read(soundscapesProvider.notifier);
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;
    final items = state.filteredItems;

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Soundscapes'),
      body: AppContent(
        child: ListView(
          padding: AppDimensions.pagePadding,
          children: [
            Text(
              'Ambient nature environments for rest, sleep, and gentle focus.',
              style: text.bodyMedium?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppDimensions.md),
            ChoiceFilterRow<SoundscapeFilter>(
              values: SoundscapeFilter.values,
              selected: state.selectedFilter,
              labelFor: (filter) => filter.label,
              onSelected: notifier.setFilter,
            ),
            const SizedBox(height: AppDimensions.lg),
            if (items.isEmpty)
              EmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'No favourite soundscapes yet',
                subtitle:
                    'Tap the heart icon on any soundscape to keep it close.',
                actionLabel: 'Show all sounds',
                onAction: () => notifier.setFilter(SoundscapeFilter.all),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = AppDimensions.md;
                  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                  final twoColumns = constraints.maxWidth >= 280 && scale < 1.8;
                  final crossAxisCount = twoColumns ? 2 : 1;
                  final cardHeight = twoColumns
                      ? (208 * scale.clamp(1.0, 1.35))
                      : (176 * scale.clamp(1.0, 1.35));

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent: cardHeight,
                    ),
                    itemBuilder: (context, index) {
                      final sound = items[index];
                      final isActive = state.activeSoundId == sound.id;
                      return SoundscapeCard(
                        soundscape: sound,
                        isActive: isActive,
                        isPlaying: isActive && state.isPlaying,
                        isLoading: isActive && state.isLoading,
                        onTap: () {
                          notifier.selectSound(sound.id, autoPlay: true);
                          context.push('/soundscapes/player');
                        },
                        onPlayTap: () => notifier.selectSound(
                          sound.id,
                          autoPlay: true,
                          toggleIfActive: true,
                        ),
                        onFavouriteTap: () =>
                            notifier.toggleFavourite(sound.id),
                      );
                    },
                  );
                },
              ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppDimensions.lg),
              Container(
                padding: const EdgeInsets.all(AppDimensions.md),
                decoration: BoxDecoration(
                  color: colors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: colors.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: colors.error,
                      size: AppDimensions.iconMd,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: Text(
                        state.errorMessage!,
                        style: text.bodySmall?.copyWith(color: colors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
