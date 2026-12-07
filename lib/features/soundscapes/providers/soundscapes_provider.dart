import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/providers/settings_provider.dart';
import '../data/models/soundscape.dart';
import '../data/soundscape_catalog.dart';
import '../services/soundscape_audio_service.dart';

/// Sleep timer presets supported by the sleep timer sheet.
enum SleepTimerPreset {
  off('Off', null),
  min5('5 minutes', Duration(minutes: 5)),
  min10('10 minutes', Duration(minutes: 10)),
  min15('15 minutes', Duration(minutes: 15)),
  min30('30 minutes', Duration(minutes: 30)),
  min45('45 minutes', Duration(minutes: 45)),
  min60('60 minutes', Duration(minutes: 60)),
  min90('90 minutes', Duration(minutes: 90)),
  custom('Custom duration', null);

  const SleepTimerPreset(this.label, this.duration);

  final String label;
  final Duration? duration;
}

/// Active sleep timer selection and live deadline-based remaining countdown.
@immutable
class SleepTimerSelection {
  const SleepTimerSelection({
    this.preset = SleepTimerPreset.off,
    this.customMinutes = 20,
    this.remaining,
    this.deadline,
  });

  final SleepTimerPreset preset;
  final int customMinutes;
  final Duration? remaining;
  final DateTime? deadline;

  bool get isActive => preset != SleepTimerPreset.off && deadline != null;

  Duration? get effectiveDuration {
    if (preset == SleepTimerPreset.off) return null;
    if (preset == SleepTimerPreset.custom) {
      return Duration(minutes: customMinutes.clamp(1, 180));
    }
    return preset.duration;
  }

  String get displayLabel {
    if (!isActive) return 'Off';
    final rem = remaining;
    if (rem == null) {
      if (preset == SleepTimerPreset.custom) {
        return '${customMinutes.clamp(1, 180)} min';
      }
      return preset.label;
    }
    final totalSeconds = rem.inSeconds.clamp(0, 180 * 60);
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  SleepTimerSelection copyWith({
    SleepTimerPreset? preset,
    int? customMinutes,
    Duration? Function()? remaining,
    DateTime? Function()? deadline,
  }) {
    return SleepTimerSelection(
      preset: preset ?? this.preset,
      customMinutes: customMinutes ?? this.customMinutes,
      remaining: remaining != null ? remaining() : this.remaining,
      deadline: deadline != null ? deadline() : this.deadline,
    );
  }
}

/// Authoritative Soundscapes state shared across Library, Player, Mini Player, and Calm.
@immutable
class SoundscapesState {
  const SoundscapesState({
    this.items = SoundscapeCatalog.items,
    this.selectedFilter = SoundscapeFilter.all,
    this.activeSoundId,
    this.isPlaying = false,
    this.isLoading = false,
    this.isRepeatEnabled = true,
    this.volume = 0.7,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.errorMessage,
    this.sleepTimer = const SleepTimerSelection(),
  });

  final List<Soundscape> items;
  final SoundscapeFilter selectedFilter;
  final String? activeSoundId;
  final bool isPlaying;
  final bool isLoading;
  final bool isRepeatEnabled;
  final double volume;
  final Duration position;
  final Duration duration;
  final String? errorMessage;
  final SleepTimerSelection sleepTimer;

  Soundscape? get activeSound {
    if (activeSoundId == null) return null;
    for (final item in items) {
      if (item.id == activeSoundId) return item;
    }
    return null;
  }

  List<Soundscape> get filteredItems {
    return switch (selectedFilter) {
      SoundscapeFilter.all => items,
      SoundscapeFilter.relax =>
        items.where((s) => s.category == SoundscapeCategory.relax).toList(),
      SoundscapeFilter.sleep =>
        items.where((s) => s.category == SoundscapeCategory.sleep).toList(),
      SoundscapeFilter.focus =>
        items.where((s) => s.category == SoundscapeCategory.focus).toList(),
      SoundscapeFilter.nature =>
        items.where((s) => s.category == SoundscapeCategory.nature).toList(),
      SoundscapeFilter.favourites => items.where((s) => s.isFavourite).toList(),
    };
  }

  SoundscapesState copyWith({
    List<Soundscape>? items,
    SoundscapeFilter? selectedFilter,
    String? Function()? activeSoundId,
    bool? isPlaying,
    bool? isLoading,
    bool? isRepeatEnabled,
    double? volume,
    Duration? position,
    Duration? duration,
    String? Function()? errorMessage,
    SleepTimerSelection? sleepTimer,
  }) {
    return SoundscapesState(
      items: items ?? this.items,
      selectedFilter: selectedFilter ?? this.selectedFilter,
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
      sleepTimer: sleepTimer ?? this.sleepTimer,
    );
  }
}

/// Centralized singleton audio engine provider.
final soundscapeAudioEngineProvider = Provider<SoundscapeAudioEngine>((ref) {
  final engine = JustAudioSoundscapeEngine();
  ref.onDispose(() {
    unawaited(engine.dispose());
  });
  return engine;
});

class SoundscapesNotifier extends Notifier<SoundscapesState> {
  static const _favouritesKey = 'mindspace_soundscape_favourites';
  static const _fadeWindow = Duration(seconds: 12);

  StreamSubscription<SoundscapePlaybackSnapshot>? _engineSub;
  Timer? _sleepTicker;
  Timer? _sleepExpiry;
  AppLifecycleListener? _lifecycleListener;
  double _userPreferredVolume = 0.7;
  bool _isFadingOut = false;

  SoundscapeAudioEngine get _engine => ref.read(soundscapeAudioEngineProvider);

  @override
  SoundscapesState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedFavs = (prefs.getStringList(_favouritesKey) ?? const <String>[])
        .toSet();
    final initialItems = [
      for (final item in SoundscapeCatalog.items)
        item.copyWith(isFavourite: savedFavs.contains(item.id)),
    ];

    final engine = ref.watch(soundscapeAudioEngineProvider);
    engine.registerNavigationCallbacks(
      onSkipToNext: nextSound,
      onSkipToPrevious: previousSound,
    );

    _engineSub?.cancel();
    _engineSub = engine.snapshotStream.listen(_onEngineSnapshot);

    _lifecycleListener?.dispose();
    _lifecycleListener = AppLifecycleListener(onResume: _syncSleepDeadline);

    ref.onDispose(() {
      _engineSub?.cancel();
      _sleepTicker?.cancel();
      _sleepExpiry?.cancel();
      _lifecycleListener?.dispose();
    });

    final snap = engine.currentSnapshot;
    _userPreferredVolume = snap.volume;
    return SoundscapesState(
      items: initialItems,
      activeSoundId: snap.activeSoundId,
      isPlaying: snap.isPlaying,
      isLoading: snap.isLoading,
      isRepeatEnabled: snap.isRepeatEnabled,
      volume: snap.volume,
      position: snap.position,
      duration: snap.duration,
      errorMessage: snap.errorMessage,
    );
  }

  void _onEngineSnapshot(SoundscapePlaybackSnapshot snap) {
    state = state.copyWith(
      activeSoundId: () => snap.activeSoundId,
      isPlaying: snap.errorMessage != null ? false : snap.isPlaying,
      isLoading: snap.isLoading,
      isRepeatEnabled: snap.isRepeatEnabled,
      volume: _isFadingOut ? _userPreferredVolume : snap.volume,
      position: snap.position,
      duration: snap.duration,
      errorMessage: () => snap.errorMessage,
    );
  }

  void setFilter(SoundscapeFilter filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Soundscape? _findById(String id) {
    for (final item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> selectSound(
    String id, {
    bool autoPlay = true,
    bool toggleIfActive = false,
  }) async {
    if (toggleIfActive &&
        state.activeSoundId == id &&
        state.errorMessage == null) {
      await togglePlayPause();
      return;
    }
    final sound = _findById(id);
    if (sound == null) return;

    final playback = _engine.currentSnapshot;
    if (playback.activeSoundId == id && playback.errorMessage == null) {
      if (autoPlay && !playback.isLoading) await _engine.play();
      return;
    }

    state = state.copyWith(activeSoundId: () => id, errorMessage: () => null);

    if (autoPlay) {
      await _engine.loadAndPlay(sound);
    }
  }

  Future<void> togglePlayPause() async {
    if (state.isLoading) return;
    final active = state.activeSound;
    if (active == null) {
      if (state.items.isEmpty) return;
      await _engine.loadAndPlay(state.items.first);
      return;
    }
    if (state.errorMessage != null ||
        _engine.currentSnapshot.activeSoundId != active.id) {
      await _engine.loadAndPlay(active);
      return;
    }
    if (state.isPlaying) {
      await _engine.pause();
    } else {
      await _engine.play();
    }
  }

  Future<void> stopAndCloseMiniPlayer() async {
    _cancelSleepTimerInternal();
    await _engine.stop();
  }

  Future<void> nextSound() => _stepSound(1);

  Future<void> previousSound() => _stepSound(-1);

  Future<void> _stepSound(int delta) async {
    final list = state.items;
    if (list.isEmpty) return;
    final currentIndex = state.activeSoundId == null
        ? 0
        : list.indexWhere((s) => s.id == state.activeSoundId);
    final safeIndex = currentIndex < 0 ? 0 : currentIndex;
    final nextIndex = (safeIndex + delta + list.length) % list.length;
    await _engine.loadAndPlay(list[nextIndex]);
  }

  Future<void> toggleFavourite(String id) async {
    final updated = [
      for (final item in state.items)
        if (item.id == id)
          item.copyWith(isFavourite: !item.isFavourite)
        else
          item,
    ];
    final favIds = updated
        .where((item) => item.isFavourite)
        .map((item) => item.id)
        .toSet()
        .toList();
    state = state.copyWith(items: updated);
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_favouritesKey, favIds);
  }

  Future<void> toggleRepeat() async {
    await _engine.setRepeat(!state.isRepeatEnabled);
  }

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _userPreferredVolume = clamped;
    _isFadingOut = false;
    state = state.copyWith(volume: clamped);
    await _engine.setVolume(clamped);
  }

  void setSleepTimer(SleepTimerPreset preset, {int? customMinutes}) {
    _cancelSleepTimerInternal();

    final safeCustom = (customMinutes ?? state.sleepTimer.customMinutes).clamp(
      1,
      180,
    );
    if (preset == SleepTimerPreset.off) {
      state = state.copyWith(
        sleepTimer: SleepTimerSelection(
          preset: SleepTimerPreset.off,
          customMinutes: safeCustom,
        ),
      );
      return;
    }

    final duration = preset == SleepTimerPreset.custom
        ? Duration(minutes: safeCustom)
        : (preset.duration ?? const Duration(minutes: 15));
    final deadline = DateTime.now().add(duration);

    state = state.copyWith(
      sleepTimer: SleepTimerSelection(
        preset: preset,
        customMinutes: safeCustom,
        remaining: duration,
        deadline: deadline,
      ),
    );

    _sleepTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _syncSleepDeadline(),
    );
    _sleepExpiry = Timer(duration, () => unawaited(_onSleepTimerExpired()));
  }

  void _cancelSleepTimerInternal() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepExpiry?.cancel();
    _sleepExpiry = null;
    if (_isFadingOut) {
      _isFadingOut = false;
      unawaited(_engine.setVolume(_userPreferredVolume));
    }
    if (state.sleepTimer.isActive) {
      state = state.copyWith(
        sleepTimer: SleepTimerSelection(
          preset: SleepTimerPreset.off,
          customMinutes: state.sleepTimer.customMinutes,
        ),
      );
    }
  }

  void _syncSleepDeadline() {
    final deadline = state.sleepTimer.deadline;
    if (deadline == null) return;

    final remaining = deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      unawaited(_onSleepTimerExpired());
      return;
    }

    if (remaining <= _fadeWindow && state.isPlaying) {
      _isFadingOut = true;
      final factor = (remaining.inMilliseconds / _fadeWindow.inMilliseconds)
          .clamp(0.0, 1.0);
      unawaited(_engine.setVolume(_userPreferredVolume * factor));
    }

    state = state.copyWith(
      sleepTimer: state.sleepTimer.copyWith(remaining: () => remaining),
    );
  }

  Future<void> _onSleepTimerExpired() async {
    if (!state.sleepTimer.isActive) return;
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepExpiry?.cancel();
    _sleepExpiry = null;
    _isFadingOut = false;

    state = state.copyWith(
      volume: _userPreferredVolume,
      sleepTimer: SleepTimerSelection(
        preset: SleepTimerPreset.off,
        customMinutes: state.sleepTimer.customMinutes,
      ),
    );
    final engine = _engine;
    await engine.pause();
    await engine.setVolume(_userPreferredVolume);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: () => null);
    }
  }
}

final soundscapesProvider =
    NotifierProvider<SoundscapesNotifier, SoundscapesState>(
      SoundscapesNotifier.new,
    );
