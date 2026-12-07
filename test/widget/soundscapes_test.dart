import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/features/exercises/presentation/screens/exercises_screen.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:mindspace/features/soundscapes/data/models/soundscape.dart';
import 'package:mindspace/features/soundscapes/data/soundscape_catalog.dart';
import 'package:mindspace/features/soundscapes/presentation/screens/soundscape_player_screen.dart';
import 'package:mindspace/features/soundscapes/presentation/screens/soundscapes_screen.dart';
import 'package:mindspace/features/soundscapes/presentation/widgets/soundscape_mini_player.dart';
import 'package:mindspace/features/soundscapes/providers/soundscapes_provider.dart';
import 'package:mindspace/features/soundscapes/services/soundscape_audio_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSoundscapeAudioEngine implements SoundscapeAudioEngine {
  FakeSoundscapeAudioEngine({this.simulateMissingAsset = false});

  final bool simulateMissingAsset;
  final _controller = StreamController<SoundscapePlaybackSnapshot>.broadcast();
  SoundscapePlaybackSnapshot _snapshot = const SoundscapePlaybackSnapshot();

  @override
  SoundscapePlaybackSnapshot get currentSnapshot => _snapshot;

  @override
  Stream<SoundscapePlaybackSnapshot> get snapshotStream => _controller.stream;

  void _emit(SoundscapePlaybackSnapshot next) {
    _snapshot = next;
    _controller.add(next);
  }

  void updateProgress(Duration position, Duration duration) {
    _emit(_snapshot.copyWith(position: position, duration: duration));
  }

  @override
  void registerNavigationCallbacks({
    Future<void> Function()? onSkipToNext,
    Future<void> Function()? onSkipToPrevious,
  }) {}

  @override
  Future<void> init() async {}

  @override
  Future<void> loadAndPlay(Soundscape sound) async {
    if (simulateMissingAsset) {
      _emit(
        _snapshot.copyWith(
          activeSoundId: () => sound.id,
          isLoading: false,
          isPlaying: false,
          errorMessage: () => 'Audio file missing (${sound.audioAsset}).',
        ),
      );
      return;
    }
    _emit(
      _snapshot.copyWith(
        activeSoundId: () => sound.id,
        isLoading: false,
        isPlaying: true,
        errorMessage: () => null,
      ),
    );
  }

  @override
  Future<void> play() async {
    if (_snapshot.errorMessage != null || _snapshot.activeSoundId == null) {
      return;
    }
    _emit(_snapshot.copyWith(isPlaying: true));
  }

  @override
  Future<void> pause() async {
    _emit(_snapshot.copyWith(isPlaying: false));
  }

  @override
  Future<void> stop() async {
    _emit(
      _snapshot.copyWith(
        activeSoundId: () => null,
        isPlaying: false,
        isLoading: false,
        errorMessage: () => null,
      ),
    );
  }

  @override
  Future<void> setRepeat(bool enabled) async {
    _emit(_snapshot.copyWith(isRepeatEnabled: enabled));
  }

  @override
  Future<void> setVolume(double volume) async {
    _emit(_snapshot.copyWith(volume: volume.clamp(0.0, 1.0)));
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

Future<Widget> _wrap(
  Widget child, {
  ThemeData? theme,
  FakeSoundscapeAudioEngine? engine,
  Map<String, Object> initialPrefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  final fakeEngine = engine ?? FakeSoundscapeAudioEngine();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      soundscapeAudioEngineProvider.overrideWithValue(fakeEngine),
    ],
    child: MaterialApp(theme: theme ?? AppTheme.light, home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SoundscapeCatalog contains all 8 required soundscapes', () {
    final titles = SoundscapeCatalog.items.map((e) => e.title).toList();
    expect(titles, [
      'Forest Rain',
      'Ocean Waves',
      'Thunderstorm',
      'Crackling Fire',
      'Flowing River',
      'Morning Birds',
      'Night Forest',
      'Gentle Wind',
    ]);
  });

  test('All soundscape recordings and artwork are bundled', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final sound in SoundscapeCatalog.items) {
      expect(sound.audioUrl, isNull, reason: sound.id);
      expect(assets, contains(sound.audioAsset));
      expect(assets, contains(sound.imageAsset));
    }
  });

  testWidgets('Sleep timer expires after the selected recording loops', (
    tester,
  ) async {
    final engine = FakeSoundscapeAudioEngine();
    addTearDown(engine.dispose);
    await tester.pumpWidget(await _wrap(const Scaffold(), engine: engine));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold)),
    );
    final notifier = container.read(soundscapesProvider.notifier);
    await notifier.selectSound('ocean_waves');
    notifier.setSleepTimer(SleepTimerPreset.min15);
    await tester.pump();

    const duration = Duration(minutes: 12);
    engine.updateProgress(duration - const Duration(seconds: 1), duration);
    await tester.pump(duration - const Duration(seconds: 1));
    final deadline = container.read(soundscapesProvider).sleepTimer.deadline;
    engine.updateProgress(Duration.zero, duration);
    await tester.pump(const Duration(seconds: 1));

    final looped = container.read(soundscapesProvider);
    expect(looped.isPlaying, isTrue);
    expect(looped.position, Duration.zero);
    expect(looped.duration, duration);
    expect(looped.sleepTimer.deadline, deadline);

    await tester.pump(const Duration(minutes: 3));
    await tester.pump();
    final expired = container.read(soundscapesProvider);
    expect(expired.isPlaying, isFalse);
    expect(expired.sleepTimer.isActive, isFalse);
    expect(expired.volume, 0.7);
  });

  test('Favourites persist in SharedPreferences across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final firstContainer = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        soundscapeAudioEngineProvider.overrideWithValue(
          FakeSoundscapeAudioEngine(),
        ),
      ],
    );
    await firstContainer
        .read(soundscapesProvider.notifier)
        .toggleFavourite('forest_rain');
    await firstContainer
        .read(soundscapesProvider.notifier)
        .toggleFavourite('ocean_waves');
    firstContainer.dispose();

    final restartedContainer = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        soundscapeAudioEngineProvider.overrideWithValue(
          FakeSoundscapeAudioEngine(),
        ),
      ],
    );
    addTearDown(restartedContainer.dispose);

    final items = restartedContainer.read(soundscapesProvider).items;
    expect(items.firstWhere((e) => e.id == 'forest_rain').isFavourite, isTrue);
    expect(items.firstWhere((e) => e.id == 'ocean_waves').isFavourite, isTrue);
    expect(
      items.firstWhere((e) => e.id == 'thunderstorm').isFavourite,
      isFalse,
    );
  });

  test(
    'Missing audio asset never sets playing state and surfaces error',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          soundscapeAudioEngineProvider.overrideWithValue(
            FakeSoundscapeAudioEngine(simulateMissingAsset: true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(soundscapesProvider.notifier)
          .selectSound('forest_rain');
      await Future<void>.delayed(Duration.zero);

      final state = container.read(soundscapesProvider);
      expect(state.isPlaying, isFalse);
      expect(state.errorMessage, contains('Audio file missing'));
    },
  );

  testWidgets('Calm screen shows Sounds category and Soundscapes section', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap(const ExercisesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Sounds'), findsOneWidget);
    expect(find.text('Soundscapes'), findsOneWidget);
    expect(find.text('View All'), findsOneWidget);
    expect(find.text('Mindfulness exercises'), findsOneWidget);

    await tester.tap(find.text('Sounds'));
    await tester.pumpAndSettle();

    expect(find.text('Forest Rain'), findsOneWidget);
    expect(find.text('Mindfulness exercises'), findsNothing);
  });

  testWidgets('SoundscapesScreen filters categories and toggles favourites', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap(const SoundscapesScreen()));
    await tester.pumpAndSettle();

    for (final filter in SoundscapeFilter.values) {
      expect(find.widgetWithText(ChoiceChip, filter.label), findsOneWidget);
    }

    await tester.tap(find.text('Favourites'));
    await tester.pumpAndSettle();
    expect(find.text('No favourite soundscapes yet'), findsOneWidget);

    await tester.tap(find.text('Show all sounds'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Play Forest Rain').first);
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SoundscapesScreen)),
    );
    expect(container.read(soundscapesProvider).activeSoundId, 'forest_rain');
    expect(container.read(soundscapesProvider).isPlaying, isTrue);
  });

  testWidgets(
    'SoundscapePlayerScreen & SleepTimerSheet work in dark mode on small screens',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        await _wrap(
          const SoundscapePlayerScreen(soundId: 'ocean_waves'),
          theme: AppTheme.dark,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ocean Waves'), findsOneWidget);
      expect(find.text('Relax'), findsOneWidget);
      expect(find.text('Set Sleep Timer'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byTooltip('Next sound'));
      await tester.pumpAndSettle();
      expect(find.text('Thunderstorm'), findsOneWidget);

      await tester.tap(find.text('Set Sleep Timer'));
      await tester.pumpAndSettle();

      expect(find.text('Sleep Timer'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('5 minutes'), findsOneWidget);
      expect(find.text('90 minutes'), findsOneWidget);
      expect(find.text('Custom duration'), findsOneWidget);

      await tester.tap(find.text('30 minutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Set Sleep Timer'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sleep Timer: 30:'), findsOneWidget);
    },
  );

  testWidgets('SoundscapeMiniPlayer appears when active and closes cleanly', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        soundscapeAudioEngineProvider.overrideWithValue(
          FakeSoundscapeAudioEngine(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(bottomNavigationBar: SoundscapeMiniPlayer()),
        ),
      ),
    );
    expect(find.text('Forest Rain'), findsNothing);

    await container
        .read(soundscapesProvider.notifier)
        .selectSound('forest_rain');
    await tester.pumpAndSettle();

    expect(find.text('Forest Rain'), findsOneWidget);

    await tester.tap(find.byTooltip('Close mini player'));
    await tester.pumpAndSettle();

    expect(find.text('Forest Rain'), findsNothing);
    expect(container.read(soundscapesProvider).activeSoundId, isNull);
  });
}
