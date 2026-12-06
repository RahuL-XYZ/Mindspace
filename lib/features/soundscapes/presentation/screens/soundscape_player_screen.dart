import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/soundscape.dart';
import '../../providers/soundscapes_provider.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/soundscape_artwork.dart';

/// Immersive full-screen Soundscape player without bottom navigation.
class SoundscapePlayerScreen extends ConsumerStatefulWidget {
  const SoundscapePlayerScreen({super.key, this.soundId});

  final String? soundId;

  @override
  ConsumerState<SoundscapePlayerScreen> createState() =>
      _SoundscapePlayerScreenState();
}

class _SoundscapePlayerScreenState
    extends ConsumerState<SoundscapePlayerScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = ref.read(soundscapesProvider);
      if (widget.soundId != null && widget.soundId != state.activeSoundId) {
        ref
            .read(soundscapesProvider.notifier)
            .selectSound(widget.soundId!, autoPlay: true);
      } else if (state.activeSoundId == null && state.items.isNotEmpty) {
        ref
            .read(soundscapesProvider.notifier)
            .selectSound(state.items.first.id, autoPlay: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(soundscapesProvider);
    final notifier = ref.read(soundscapesProvider.notifier);
    final sound =
        state.activeSound ??
        (state.items.isNotEmpty ? state.items.first : null);

    if (sound == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    const lightInk = Color(0xFFF6F7F2);
    final text = Theme.of(context).textTheme;
    final accent = sound.palette.accentColor;

    return Scaffold(
      backgroundColor: sound.palette.bottomColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: AppDimensions.transition(context),
            child: SizedBox.expand(
              key: ValueKey(sound.id),
              child: SoundscapeArtwork(soundscape: sound),
            ),
          ),
          // Subtle dark gradient overlays for readability & depth.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.35, 0.7, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.56),
                  Colors.black.withValues(alpha: 0.18),
                  Colors.black.withValues(alpha: 0.44),
                  Colors.black.withValues(alpha: 0.8),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppDimensions.contentMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.xl,
                    vertical: AppDimensions.md,
                  ),
                  child: Column(
                    children: [
                      _PlayerTopBar(
                        sound: sound,
                        onMinimize: () => context.pop(),
                        onFavourite: () => notifier.toggleFavourite(sound.id),
                        onShare: () async {
                          try {
                            await SharePlus.instance.share(
                              ShareParams(
                                text:
                                    '${sound.title} — ${sound.description}\n\nListening on Mindspace',
                                subject: '${sound.title} • Mindspace',
                              ),
                            );
                          } catch (_) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Unable to open the share sheet on this device.',
                                  ),
                                ),
                              );
                          }
                        },
                      ),
                      const Spacer(),
                      _GlassPlaybackPanel(
                        sound: sound,
                        isPlaying: state.isPlaying,
                        isLoading: state.isLoading,
                        isRepeatEnabled: state.isRepeatEnabled,
                        volume: state.volume,
                        sleepTimer: state.sleepTimer,
                        errorMessage: state.errorMessage,
                        accent: accent,
                        lightInk: lightInk,
                        text: text,
                        onPlayPause: notifier.togglePlayPause,
                        onPrevious: notifier.previousSound,
                        onNext: notifier.nextSound,
                        onToggleRepeat: notifier.toggleRepeat,
                        onVolumeChanged: notifier.setVolume,
                        onOpenSleepTimer: () => showSleepTimerSheet(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerTopBar extends StatelessWidget {
  const _PlayerTopBar({
    required this.sound,
    required this.onMinimize,
    required this.onFavourite,
    required this.onShare,
  });

  final Soundscape sound;
  final VoidCallback onMinimize;
  final VoidCallback onFavourite;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _TranslucentIconButton(
          tooltip: 'Minimize player',
          icon: Icons.keyboard_arrow_down_rounded,
          onPressed: onMinimize,
        ),
        const Spacer(),
        _TranslucentIconButton(
          tooltip: sound.isFavourite
              ? 'Remove from favourites'
              : 'Add to favourites',
          icon: sound.isFavourite
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          iconColor: sound.isFavourite
              ? const Color(0xFFE58C8A)
              : const Color(0xFFF6F7F2),
          onPressed: onFavourite,
        ),
        const SizedBox(width: AppDimensions.sm),
        _TranslucentIconButton(
          tooltip: 'Share soundscape',
          icon: Icons.ios_share_rounded,
          onPressed: onShare,
        ),
      ],
    );
  }
}

class _TranslucentIconButton extends StatelessWidget {
  const _TranslucentIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.iconColor = const Color(0xFFF6F7F2),
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.34),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: AppDimensions.minTouchTarget,
            height: AppDimensions.minTouchTarget,
            child: Icon(icon, color: iconColor, size: AppDimensions.iconMd),
          ),
        ),
      ),
    );
  }
}

class _GlassPlaybackPanel extends StatelessWidget {
  const _GlassPlaybackPanel({
    required this.sound,
    required this.isPlaying,
    required this.isLoading,
    required this.isRepeatEnabled,
    required this.volume,
    required this.sleepTimer,
    required this.errorMessage,
    required this.accent,
    required this.lightInk,
    required this.text,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onToggleRepeat,
    required this.onVolumeChanged,
    required this.onOpenSleepTimer,
  });

  final Soundscape sound;
  final bool isPlaying;
  final bool isLoading;
  final bool isRepeatEnabled;
  final double volume;
  final SleepTimerSelection sleepTimer;
  final String? errorMessage;
  final Color accent;
  final Color lightInk;
  final TextTheme text;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleRepeat;
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback onOpenSleepTimer;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.xl),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                sound.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.headlineMedium?.copyWith(color: lightInk),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                sound.category.label,
                textAlign: TextAlign.center,
                style: text.titleSmall?.copyWith(color: accent),
              ),
              if (errorMessage != null) ...[
                const SizedBox(height: AppDimensions.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.md,
                    vertical: AppDimensions.sm,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFFFD5D5),
                        size: AppDimensions.iconSm,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: Text(
                          errorMessage!,
                          style: text.bodySmall?.copyWith(
                            color: const Color(0xFFFFE5E5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppDimensions.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: isRepeatEnabled ? 'Repeat on' : 'Repeat off',
                    onPressed: onToggleRepeat,
                    icon: Icon(
                      Icons.repeat_rounded,
                      color: isRepeatEnabled
                          ? accent
                          : lightInk.withValues(alpha: 0.56),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous sound',
                    onPressed: onPrevious,
                    iconSize: 32,
                    icon: Icon(Icons.skip_previous_rounded, color: lightInk),
                  ),
                  Semantics(
                    button: true,
                    label: isPlaying ? 'Pause' : 'Play',
                    child: Material(
                      color: accent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onPlayPause,
                        child: SizedBox(
                          width: 68,
                          height: 68,
                          child: isLoading
                              ? const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.8,
                                    color: Color(0xFF17271B),
                                  ),
                                )
                              : Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 36,
                                  color: const Color(0xFF17271B),
                                ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next sound',
                    onPressed: onNext,
                    iconSize: 32,
                    icon: Icon(Icons.skip_next_rounded, color: lightInk),
                  ),
                  const SizedBox(width: AppDimensions.minTouchTarget),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),
              Row(
                children: [
                  Icon(
                    volume <= 0.01
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: lightInk.withValues(alpha: 0.8),
                    size: AppDimensions.iconSm,
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: accent,
                        inactiveTrackColor: Colors.white.withValues(
                          alpha: 0.22,
                        ),
                        thumbColor: lightInk,
                        overlayColor: accent.withValues(alpha: 0.2),
                      ),
                      child: Slider(
                        value: volume,
                        onChanged: onVolumeChanged,
                        semanticFormatterCallback: (v) =>
                            'Volume ${(v * 100).round()} percent',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              OutlinedButton.icon(
                onPressed: onOpenSleepTimer,
                style: OutlinedButton.styleFrom(
                  foregroundColor: lightInk,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                ),
                icon: const Icon(
                  Icons.bedtime_outlined,
                  size: AppDimensions.iconSm,
                ),
                label: Text(
                  sleepTimer.isActive
                      ? 'Sleep Timer: ${sleepTimer.displayLabel}'
                      : 'Set Sleep Timer',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
