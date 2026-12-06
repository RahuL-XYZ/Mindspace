import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/soundscape.dart';
import 'soundscape_artwork.dart';

/// Full-bleed nature card used in the Soundscapes library grid and Calm preview.
class SoundscapeCard extends StatelessWidget {
  const SoundscapeCard({
    super.key,
    required this.soundscape,
    required this.isActive,
    required this.isPlaying,
    required this.onTap,
    required this.onPlayTap,
    required this.onFavouriteTap,
    this.isLoading = false,
    this.compact = false,
  });

  final Soundscape soundscape;
  final bool isActive;
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onTap;
  final VoidCallback onPlayTap;
  final VoidCallback onFavouriteTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const lightInk = Color(0xFFF6F7F2);
    final accent = soundscape.palette.accentColor;

    return Semantics(
      button: true,
      label: '${soundscape.title}, ${soundscape.category.label} soundscape',
      child: Material(
        color: soundscape.palette.bottomColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SoundscapeArtwork(soundscape: soundscape),
              // Subtle gradient overlay for crisp text readability.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.38, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.34),
                      Colors.black.withValues(alpha: 0.14),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),
              if (isActive)
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.9),
                      width: 2,
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.all(
                  compact ? AppDimensions.md : AppDimensions.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.xs,
                            ),
                            decoration: ShapeDecoration(
                              color: Colors.black.withValues(alpha: 0.36),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              soundscape.category.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(color: lightInk),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Semantics(
                          button: true,
                          label: soundscape.isFavourite
                              ? 'Remove ${soundscape.title} from favourites'
                              : 'Add ${soundscape.title} to favourites',
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.32),
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: onFavouriteTap,
                              child: SizedBox(
                                width: 36,
                                height: 36,
                                child: Icon(
                                  soundscape.isFavourite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 18,
                                  color: soundscape.isFavourite
                                      ? const Color(0xFFE58C8A)
                                      : lightInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                soundscape.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium?.copyWith(
                                  color: lightInk,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                soundscape.description,
                                maxLines: compact ? 1 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall?.copyWith(
                                  color: lightInk.withValues(alpha: 0.84),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Semantics(
                          button: true,
                          label: isActive && isPlaying
                              ? 'Pause ${soundscape.title}'
                              : 'Play ${soundscape.title}',
                          child: Material(
                            color: isActive
                                ? accent
                                : lightInk.withValues(alpha: 0.92),
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: onPlayTap,
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: isLoading
                                    ? const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Color(0xFF17271B),
                                        ),
                                      )
                                    : Icon(
                                        isActive && isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        size: 22,
                                        color: const Color(0xFF17271B),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
