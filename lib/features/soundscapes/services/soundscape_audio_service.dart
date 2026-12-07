import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/soundscape.dart';
import 'soundscape_asset_uri.dart'
    if (dart.library.js_interop) 'soundscape_asset_uri_web.dart';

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
    : _player = player ?? AudioPlayer(handleInterruptions: false);

  final AudioPlayer _player;
  final _controller = StreamController<SoundscapePlaybackSnapshot>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  SoundscapePlaybackSnapshot _snapshot = const SoundscapePlaybackSnapshot();
  _MindspaceAudioHandler? _audioHandler;
  AudioSession? _session;
  Set<String>? _bundledAssets;
  // just_audio retains registered sources until disposal. Reuse each URI's
  // descriptor when switching back so those registrations stay bounded.
  final _sources = <String, AudioSource>{};

  Future<void>? _initialization;
  Future<void> _sourceOperation = Future<void>.value();
  bool _disposed = false;
  int _loadToken = 0;
  bool _loadingSource = false;
  bool _shouldPlay = false;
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
    _audioHandler?.publishState(next, _player.processingState);
  }

  @override
  Future<void> init() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_disposed) return;
    await _player.setLoopMode(
      _snapshot.isRepeatEnabled ? LoopMode.one : LoopMode.off,
    );
    await _player.setVolume(_preferredVolume);

    _subscriptions.add(
      _player.playerEventStream.listen((_) => _syncPlayerState()),
    );

    await _initAudioSession();
    await _initBackgroundService();
  }

  void _syncPlayerState({Duration? loadedDuration}) {
    if (_loadingSource ||
        _snapshot.activeSoundId == null ||
        _snapshot.errorMessage != null) {
      return;
    }
    final processing = _player.processingState;
    _emit(
      _snapshot.copyWith(
        isPlaying: _player.playing && processing != ProcessingState.completed,
        isLoading:
            processing == ProcessingState.loading ||
            processing == ProcessingState.buffering,
        position: _player.position,
        duration: loadedDuration ?? _player.duration ?? _snapshot.duration,
      ),
    );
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
  Future<void> loadAndPlay(Soundscape sound) {
    if (_disposed) return Future<void>.value();
    final token = ++_loadToken;
    _pausedByInterruption = false;
    _loadingSource = true;
    _shouldPlay = true;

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

    return _sourceOperation = _sourceOperation.then((_) => _load(sound, token));
  }

  Future<void> _load(Soundscape sound, int token) async {
    if (token != _loadToken) return;
    try {
      await init();
      if (token != _loadToken) return;
      await _player.pause();
      if (token != _loadToken) return;
      _audioHandler?.updateSoundMetadata(sound);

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
      final uri = hasRemoteUrl
          ? Uri.parse(sound.audioUrl!)
          : soundscapeAssetUri(sound.audioAsset);
      final source = _sources.putIfAbsent(
        uri.toString(),
        () => AudioSource.uri(uri),
      );
      final duration = await _player.setAudioSource(source);

      if (token != _loadToken) return;
      _loadingSource = false;
      _syncPlayerState(loadedDuration: duration);
      if (_shouldPlay) await play();
    } on PlayerException catch (e) {
      if (token != _loadToken) return;
      _emit(
        _snapshot.copyWith(
          isLoading: false,
          isPlaying: false,
          errorMessage: () => e.message ?? 'Unable to play "${sound.title}".',
        ),
      );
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
    } finally {
      if (token == _loadToken) _loadingSource = false;
    }
  }

  @override
  Future<void> play() async {
    if (_disposed ||
        _snapshot.errorMessage != null ||
        _snapshot.activeSoundId == null) {
      return;
    }
    _shouldPlay = true;
    if (_loadingSource || _snapshot.isPlaying) return;
    final token = _loadToken;
    if (_player.processingState == ProcessingState.completed) {
      await _player.pause();
      if (token != _loadToken || !_shouldPlay) return;
      await _player.seek(Duration.zero);
    }
    if (token != _loadToken || !_shouldPlay) return;
    // just_audio's play future lasts until pause, stop, or completion.
    unawaited(_playUntilPaused(token));
  }

  Future<void> _playUntilPaused(int token) async {
    try {
      await _player.play();
    } catch (_) {
      if (token != _loadToken || !_shouldPlay) return;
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
    _shouldPlay = false;
    _pausedByInterruption = false;
    if (!_player.playing) return;
    try {
      await _player.pause();
    } catch (_) {}
  }

  @override
  Future<void> stop() {
    if (_disposed) return Future<void>.value();
    _loadToken++;
    _loadingSource = false;
    _shouldPlay = false;
    _pausedByInterruption = false;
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
    return _sourceOperation = _sourceOperation.then((_) async {
      try {
        await _player.stop();
        await _player.clearAudioSources();
      } catch (_) {}
      try {
        await _session?.setActive(false);
      } catch (_) {}
    });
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
    if (_disposed) return;
    _disposed = true;
    _loadToken++;
    _shouldPlay = false;
    await _initialization?.catchError((Object _) {});
    _audioHandler?.publishState(
      const SoundscapePlaybackSnapshot(),
      ProcessingState.idle,
    );
    _audioHandler?.detach();
    _onSkipToNext = null;
    _onSkipToPrevious = null;
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    await _player.dispose();
    try {
      await _session?.setActive(false);
    } catch (_) {}
    _sources.clear();
    await _controller.close();
  }
}

class _MindspaceAudioHandler extends BaseAudioHandler {
  _MindspaceAudioHandler({
    required this._onPlay,
    required this._onPause,
    required this._onStop,
    required this._onSkipToNext,
    required this._onSkipToPrevious,
  });

  Future<void> Function()? _onPlay;
  Future<void> Function()? _onPause;
  Future<void> Function()? _onStop;
  Future<void> Function()? _onSkipToNext;
  Future<void> Function()? _onSkipToPrevious;

  void detach() {
    _onPlay = null;
    _onPause = null;
    _onStop = null;
    _onSkipToNext = null;
    _onSkipToPrevious = null;
  }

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

  void publishState(
    SoundscapePlaybackSnapshot snapshot,
    ProcessingState state,
  ) {
    final item = mediaItem.value;
    final idle = snapshot.activeSoundId == null;
    if (idle && item != null) {
      mediaItem.add(null);
    } else if (item != null &&
        item.id == snapshot.activeSoundId &&
        snapshot.duration > Duration.zero &&
        snapshot.duration != item.duration) {
      mediaItem.add(item.copyWith(duration: snapshot.duration));
    }

    final processing = switch (snapshot) {
      _ when idle => AudioProcessingState.idle,
      _ when snapshot.errorMessage != null => AudioProcessingState.error,
      _ when state == ProcessingState.buffering =>
        AudioProcessingState.buffering,
      _ when snapshot.isLoading => AudioProcessingState.loading,
      _ when state == ProcessingState.completed =>
        AudioProcessingState.completed,
      _ => AudioProcessingState.ready,
    };
    final previous = playbackState.value;
    if (previous.processingState == processing &&
        previous.playing == snapshot.isPlaying &&
        previous.updatePosition == snapshot.position) {
      return;
    }
    playbackState.add(
      PlaybackState(
        controls: idle
            ? const []
            : [
                MediaControl.skipToPrevious,
                snapshot.isPlaying ? MediaControl.pause : MediaControl.play,
                MediaControl.skipToNext,
                MediaControl.stop,
              ],
        processingState: processing,
        playing: snapshot.isPlaying,
        updatePosition: snapshot.position,
      ),
    );
  }

  @override
  Future<void> play() async => _onPlay?.call();

  @override
  Future<void> pause() async => _onPause?.call();

  @override
  Future<void> stop() async => _onStop?.call();

  @override
  Future<void> skipToNext() async => _onSkipToNext?.call();

  @override
  Future<void> skipToPrevious() async => _onSkipToPrevious?.call();
}
