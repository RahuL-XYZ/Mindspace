import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/soundscape.dart';

/// Snapshot of the centralized audio engine's authoritative playback state.
@immutable
class SoundscapePlaybackSnapshot {
  const SoundscapePlaybackSnapshot({
    this.activeSoundId,
    this.isPlaying = false,
    this.isLoading = false,
    this.isRepeatEnabled = true,
    this.volume = 0.7,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.errorMessage,
  });

  final String? activeSoundId;
  final bool isPlaying;
  final bool isLoading;
  final bool isRepeatEnabled;
  final double volume;
  final Duration position;
  final Duration duration;
  final String? errorMessage;

  SoundscapePlaybackSnapshot copyWith({
    String? Function()? activeSoundId,
    bool? isPlaying,
    bool? isLoading,
    bool? isRepeatEnabled,
    double? volume,
    Duration? position,
    Duration? duration,
    String? Function()? errorMessage,
  }) {
    return SoundscapePlaybackSnapshot(
      activeSoundId: activeSoundId != null
          ? activeSoundId()
          : this.activeSoundId,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isRepeatEnabled: isRepeatEnabled ?? this.isRepeatEnabled,
      volume: volume ?? this.volume,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    );
  }
}

/// Abstract audio engine interface shared by production and test implementations.
abstract class SoundscapeAudioEngine {
  Stream<SoundscapePlaybackSnapshot> get snapshotStream;
  SoundscapePlaybackSnapshot get currentSnapshot;

  void registerNavigationCallbacks({
    Future<void> Function()? onSkipToNext,
    Future<void> Function()? onSkipToPrevious,
  });

  Future<void> init();
  Future<void> loadAndPlay(Soundscape sound);
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> setVolume(double volume);
  Future<void> setRepeat(bool enabled);
  Future<void> dispose();
}

/// Production audio engine backed by `just_audio`, `audio_service`, and `audio_session`.
class JustAudioSoundscapeEngine implements SoundscapeAudioEngine {
  JustAudioSoundscapeEngine({AudioPlayer? player})
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  final _controller = StreamController<SoundscapePlaybackSnapshot>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  SoundscapePlaybackSnapshot _snapshot = const SoundscapePlaybackSnapshot();
  _MindspaceAudioHandler? _audioHandler;
  AudioSession? _session;
  Set<String>? _bundledAssets;

  bool _initialized = false;
  bool _disposed = false;
  int _loadToken = 0;
  bool _pausedByInterruption = false;
  bool _ducked = false;
  double _preferredVolume = 0.7;

  Future<void> Function()? _onSkipToNext;
  Future<void> Function()? _onSkipToPrevious;

  @override
  Stream<SoundscapePlaybackSnapshot> get snapshotStream => _controller.stream;

  @override
  SoundscapePlaybackSnapshot get currentSnapshot => _snapshot;

  @override
  void registerNavigationCallbacks({
    Future<void> Function()? onSkipToNext,
    Future<void> Function()? onSkipToPrevious,
  }) {
    _onSkipToNext = onSkipToNext;
    _onSkipToPrevious = onSkipToPrevious;
  }

  void _emit(SoundscapePlaybackSnapshot next) {
    if (_disposed) return;
    _snapshot = next;
    _controller.add(next);
    _audioHandler?.publishState(
      playing: next.isPlaying,
      loading: next.isLoading,
      position: next.position,
    );
  }

  @override
  Future<void> init() async {
    if (_initialized || _disposed) return;
    _initialized = true;

    await _player.setLoopMode(
      _snapshot.isRepeatEnabled ? LoopMode.one : LoopMode.off,
    );
    await _player.setVolume(_preferredVolume);

    _subscriptions.add(
      _player.playerStateStream.listen((playerState) {
        final processing = playerState.processingState;
        final loading =
            processing == ProcessingState.loading ||
            processing == ProcessingState.buffering;
        final completed = processing == ProcessingState.completed;
        final playing = playerState.playing && !completed;
        _emit(
          _snapshot.copyWith(
            isPlaying: _snapshot.errorMessage != null ? false : playing,
            isLoading: loading,
          ),
        );
      }),
    );

    _subscriptions.add(
      _player.positionStream.listen((position) {
        _emit(_snapshot.copyWith(position: position));
      }),
    );

    _subscriptions.add(
      _player.durationStream.listen((duration) {
        _emit(_snapshot.copyWith(duration: duration ?? Duration.zero));
      }),
    );

    await _initAudioSession();
    await _initBackgroundService();
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      _session = session;

      _subscriptions.add(
        session.becomingNoisyEventStream.listen((_) async {
          _pausedByInterruption = false;
          await pause();
        }),
      );

      _subscriptions.add(
        session.interruptionEventStream.listen((event) async {
          if (event.begin) {
            switch (event.type) {
              case AudioInterruptionType.duck:
                _ducked = true;
                await _player.setVolume((_preferredVolume * 0.35).clamp(0, 1));
              case AudioInterruptionType.pause:
              case AudioInterruptionType.unknown:
                if (_snapshot.isPlaying) {
                  _pausedByInterruption = true;
                  await _player.pause();
                } else {
                  _pausedByInterruption = false;
                }
            }
          } else {
            switch (event.type) {
              case AudioInterruptionType.duck:
                if (_ducked) {
                  _ducked = false;
                  await _player.setVolume(_preferredVolume);
                }
              case AudioInterruptionType.pause:
                if (_pausedByInterruption) {
                  _pausedByInterruption = false;
                  await play();
                }
              case AudioInterruptionType.unknown:
                _pausedByInterruption = false;
            }
          }
        }),
      );
    } on MissingPluginException {
      // Safe fallback in headless/test environments.
    } catch (e) {
      debugPrint('AudioSession init error: $e');
    }
  }

  Future<void> _initBackgroundService() async {
    try {
      _audioHandler = await AudioService.init(
        builder: () => _MindspaceAudioHandler(
          onPlay: play,
          onPause: pause,
          onStop: stop,
          onSkipToNext: () async => _onSkipToNext?.call(),
          onSkipToPrevious: () async => _onSkipToPrevious?.call(),
        ),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.mindspace.mindspace.soundscapes',
          androidNotificationChannelName: 'Mindspace Soundscapes',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } on MissingPluginException {
      // Safe fallback in headless/test environments.
    } catch (e) {
      debugPrint('AudioService init error: $e');
    }
  }

  Future<bool> _assetExists(String assetPath) async {
    try {
      _bundledAssets ??= await AssetManifest.loadFromAssetBundle(rootBundle)
          .then((manifest) => manifest.listAssets().toSet());
      return _bundledAssets!.contains(assetPath);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> loadAndPlay(Soundscape sound) async {
    await init();
    final token = ++_loadToken;
    _pausedByInterruption = false;

    _emit(
      _snapshot.copyWith(
        activeSoundId: () => sound.id,
        isLoading: true,
        isPlaying: false,
        position: Duration.zero,
        duration: Duration.zero,
        errorMessage: () => null,
      ),
    );

    _audioHandler?.updateSoundMetadata(sound);

    try {
      final hasRemoteUrl = sound.audioUrl != null && sound.audioUrl!.isNotEmpty;
      if (!hasRemoteUrl && !await _assetExists(sound.audioAsset)) {
        if (token != _loadToken) return;
        _emit(
          _snapshot.copyWith(
            isLoading: false,
            isPlaying: false,
            errorMessage: () =>
                'Audio file missing (${sound.audioAsset}). Add the asset listed in ASSETS_MANIFEST.md to enable playback.',
          ),
        );
        return;
      }

      if (token != _loadToken) return;
      final source = hasRemoteUrl
          ? AudioSource.uri(Uri.parse(sound.audioUrl!))
          : AudioSource.asset(sound.audioAsset);
      await _player.setAudioSource(source);

      if (token != _loadToken) return;
      await _player.setLoopMode(
        _snapshot.isRepeatEnabled ? LoopMode.one : LoopMode.off,
      );
      await _player.setVolume(_preferredVolume);
      await play();
    } on PlayerException catch (e) {
      if (token != _loadToken) return;
      _emit(
        _snapshot.copyWith(
          isLoading: false,
          isPlaying: false,
          errorMessage: () => e.message ?? 'Unable to play "${sound.title}".',
        ),
      );
    } on PlayerInterruptedException {
      // Expected when rapid sound switching supersedes an in-flight load.
    } catch (_) {
      if (token != _loadToken) return;
      _emit(
        _snapshot.copyWith(
          isLoading: false,
          isPlaying: false,
          errorMessage: () =>
              'Could not load "${sound.title}". Please verify the audio asset.',
        ),
      );
    }
  }

  @override
  Future<void> play() async {
    await init();
    if (_snapshot.errorMessage != null || _snapshot.activeSoundId == null) {
      return;
    }
    if (_snapshot.isPlaying) return;
    try {
      await _session?.setActive(true);
    } catch (_) {}
    try {
      await _player.play();
    } catch (_) {
      _emit(
        _snapshot.copyWith(
          isPlaying: false,
          isLoading: false,
          errorMessage: () => 'Playback could not be started.',
        ),
      );
    }
  }

  @override
  Future<void> pause() async {
    _pausedByInterruption = false;
    if (!_snapshot.isPlaying && !_player.playing) return;
    try {
      await _player.pause();
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    _loadToken++;
    _pausedByInterruption = false;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _session?.setActive(false);
    } catch (_) {}
    _emit(
      _snapshot.copyWith(
        activeSoundId: () => null,
        isPlaying: false,
        isLoading: false,
        position: Duration.zero,
        duration: Duration.zero,
        errorMessage: () => null,
      ),
    );
  }

  @override
  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    _preferredVolume = clamped;
    _ducked = false;
    try {
      await _player.setVolume(clamped);
    } catch (_) {}
    _emit(_snapshot.copyWith(volume: clamped));
  }

  @override
  Future<void> setRepeat(bool enabled) async {
    try {
      await _player.setLoopMode(enabled ? LoopMode.one : LoopMode.off);
    } catch (_) {}
    _emit(_snapshot.copyWith(isRepeatEnabled: enabled));
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    await _player.dispose();
    await _controller.close();
  }
}

class _MindspaceAudioHandler extends BaseAudioHandler {
  _MindspaceAudioHandler({
    required Future<void> Function() onPlay,
    required Future<void> Function() onPause,
    required Future<void> Function() onStop,
    required Future<void> Function() onSkipToNext,
    required Future<void> Function() onSkipToPrevious,
  }) : _onPlay = onPlay,
       _onPause = onPause,
       _onStop = onStop,
       _onSkipToNext = onSkipToNext,
       _onSkipToPrevious = onSkipToPrevious;

  final Future<void> Function() _onPlay;
  final Future<void> Function() _onPause;
  final Future<void> Function() _onStop;
  final Future<void> Function() _onSkipToNext;
  final Future<void> Function() _onSkipToPrevious;

  void updateSoundMetadata(Soundscape sound) {
    mediaItem.add(
      MediaItem(
        id: sound.id,
        album: 'Mindspace',
        title: sound.title,
        artist: sound.category.label,
        displaySubtitle: sound.description,
      ),
    );
  }

  void publishState({
    required bool playing,
    required bool loading,
    required Duration position,
  }) {
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.play,
          MediaAction.pause,
          MediaAction.stop,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
        },
        processingState: loading
            ? AudioProcessingState.loading
            : AudioProcessingState.ready,
        playing: playing,
        updatePosition: position,
      ),
    );
  }

  @override
  Future<void> play() => _onPlay();

  @override
  Future<void> pause() => _onPause();

  @override
  Future<void> stop() => _onStop();

  @override
  Future<void> skipToNext() => _onSkipToNext();

  @override
  Future<void> skipToPrevious() => _onSkipToPrevious();
}
