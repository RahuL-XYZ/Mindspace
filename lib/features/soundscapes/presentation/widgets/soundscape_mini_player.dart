import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../providers/soundscapes_provider.dart';
import 'soundscape_artwork.dart';

/// Compact active-soundscape bar docked above [AppBottomNavigation] inside [BottomNavShell].
class SoundscapeMiniPlayer extends ConsumerWidget {
  const SoundscapeMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(soundscapesProvider);
    final active = state.activeSound;
    if (active == null) return const SizedBox.shrink();

    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;
    final notifier = ref.read(soundscapesProvider.notifier);

    final statusSubtitle = state.errorMessage != null
        ? '${active.category.label} • Audio unavailable'
        : state.isLoading
        ? '${active.category.label} • Loading…'
        : state.sleepTimer.isActive
        ? '${active.category.label} • Sleep ${state.sleepTimer.displayLabel}'
        : active.category.label;

    return Material(
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppDimensions.contentMaxWidth,
            ),
            child: InkWell(
              onTap: () => context.push('/soundscapes/player'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                  vertical: AppDimensions.sm,
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: SoundscapeArtwork(
                          soundscape: active,
                          showFallbackMotif: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            active.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall,
                          ),
                          Text(
                            statusSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: state.errorMessage != null
                                  ? colors.error
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.isLoading)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: colors.primary,
                          ),
                        ),
                      )
                    else
                      IconButton(
                        tooltip: state.isPlaying
                            ? 'Pause ${active.title}'
                            : 'Play ${active.title}',
                        onPressed: notifier.togglePlayPause,
                        icon: Icon(
                          state.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: colors.primary,
                        ),
                      ),
                    IconButton(
                      tooltip: 'Close mini player',
                      onPressed: notifier.stopAndCloseMiniPlayer,
                      icon: Icon(
                        Icons.close_rounded,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
