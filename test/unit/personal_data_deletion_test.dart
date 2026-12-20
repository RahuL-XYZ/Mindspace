import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/day/data/life_day.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/journal/providers/journal_provider.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/mood/providers/mood_provider.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:mindspace/features/sync/data/firestore_sync_service.dart';
import 'package:mindspace/features/sync/providers/sync_provider.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storage;
  late SharedPreferences prefs;
  late ProviderContainer container;
  late _Cloud cloud;

  Future<void> openBoxes() async {
    Hive.init(storage.path);
    HiveDatabase.registerAdapters();
    await Future.wait([
      Hive.openBox<MoodEntry>(HiveDatabase.moodBoxName),
      Hive.openBox<ThoughtEntry>(HiveDatabase.thoughtBoxName),
      Hive.openBox<JournalEntry>(HiveDatabase.journalBoxName),
      Hive.openBox<Habit>(HiveDatabase.habitBoxName),
      Hive.openBox<HabitCompletion>(HiveDatabase.habitCompletionBoxName),
      Hive.openBox<SleepEntry>(HiveDatabase.sleepBoxName),
      HiveDatabase.openLifeBoxes(),
    ]);
  }

  ProviderContainer newContainer() => ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      firestoreSyncServiceProvider.overrideWithValue(cloud),
    ],
  );

  setUp(() async {
    storage = await Directory.systemTemp.createTemp('mindspace-erase-test-');
    await openBoxes();
    SharedPreferences.setMockInitialValues({
      'mindspace_user_name': 'Fixture name',
      'unrelated_setting': true,
    });
    prefs = await SharedPreferences.getInstance();
    cloud = _Cloud();
    container = newContainer();

    final date = DateTime(2025, 1, 2);
    await Future.wait([
      HiveDatabase.moodBox.put(
        'mood',
        MoodEntry(
          id: 'mood',
          moodIndex: 1,
          emotionIndices: const [],
          note: 'Fixture note',
          intensity: 5,
          createdAt: date,
        ),
      ),
      HiveDatabase.thoughtBox.put(
        'thought',
        ThoughtEntry(
          id: 'thought',
          title: 'Fixture',
          thought: 'Fixture thought',
          triggerIndex: 0,
          emotionIndex: 0,
          intensityBefore: 5,
          balancedThought: 'Fixture reframe',
          createdAt: date,
          updatedAt: date,
        ),
      ),
      HiveDatabase.journalBox.put(
        'journal',
        JournalEntry(
          id: 'journal',
          content: 'Fixture reflection',
          createdAt: date,
          updatedAt: date,
        ),
      ),
      HiveDatabase.habitBox.put(
        'habit',
        Habit(
          id: 'habit',
          name: 'Fixture habit',
          isActive: true,
          createdAt: date,
        ),
      ),
      HiveDatabase.habitCompletionBox.put(
        'completion',
        HabitCompletion(
          id: 'completion',
          habitId: 'habit',
          date: date,
          isCompleted: true,
        ),
      ),
      HiveDatabase.sleepBox.put(
        'sleep',
        SleepEntry(
          id: 'sleep',
          sleepTime: date,
          wakeTime: date.add(const Duration(hours: 8)),
          duration: 8,
          quality: 4,
          date: date,
        ),
      ),
      HiveDatabase.localHabitBox.put(
        'only_here',
        Habit(id: 'only_here', name: 'Local habit', createdAt: date),
      ),
      HiveDatabase.localHabitCompletionBox.put(
        'only_here_20250102',
        HabitCompletion(
          id: 'only_here_20250102',
          habitId: 'only_here',
          date: date,
          isCompleted: true,
        ),
      ),
      HiveDatabase.lifeDayBox.put(
        '2025-01-02',
        const LifeDay(events: {'fixture': 'Local event'}).toMap(),
      ),
      HiveDatabase.wellnessBox.put(
        'goals',
        const {'version': 1, 'hydrationTargetMl': 3000},
      ),
      HiveDatabase.productivityBox.put(
        'timer:active',
        {'version': 1, 'kind': 'focus', 'label': 'Deep', 'totalSeconds': 60, 'remainingSecondsAtSave': 60, 'status': 'idle', 'updatedAt': date},
      ),
      HiveDatabase.financeBox.put(
        'pref:currency',
        const {'version': 1, 'code': 'INR'},
      ),
    ]);
  });

  tearDown(() async {
    container.dispose();
    await Hive.close();
    await storage.delete(recursive: true);
  });

  Future<String?> erase(String? uid) => container
      .read(personalDataDeletionProvider.notifier)
      .erase(confirmedUid: uid);

  List<int> localCounts() => [
    HiveDatabase.moodBox.length,
    HiveDatabase.thoughtBox.length,
    HiveDatabase.journalBox.length,
    HiveDatabase.habitBox.length,
    HiveDatabase.habitCompletionBox.length,
    HiveDatabase.sleepBox.length,
    HiveDatabase.localHabitBox.length,
    HiveDatabase.localHabitCompletionBox.length,
    HiveDatabase.lifeDayBox.length,
    HiveDatabase.wellnessBox.length,
    HiveDatabase.productivityBox.length,
    HiveDatabase.financeBox.length,
  ];

  test('local erase clears legacy and daily-life boxes and stays cleared across a restart', () async {
    expect(container.read(moodListProvider), hasLength(1));
    container.read(journalSearchQueryProvider.notifier).state =
        'private search';
    expect(await erase(null), 'Wellness data deleted from this device.');
    expect(localCounts(), everyElement(0));
    expect(container.read(moodListProvider), isEmpty);
    expect(container.read(journalSearchQueryProvider), isEmpty);
    expect(cloud.erasures, isEmpty);
    expect(prefs.getString('mindspace_user_name'), 'Fixture name');
    expect(prefs.getBool('unrelated_setting'), isTrue);

    container.dispose();
    await Hive.close();
    await openBoxes();
    await prefs.reload();
    container = newContainer();
    expect(localCounts(), everyElement(0));
    expect(
      PersonalDataDeletionController.shouldSeedDefaultHabits(prefs),
      isFalse,
    );
    expect(container.read(personalDataDeletionProvider).blocksSync, isFalse);
  });

  test('cloud erase drains active sync, prevents duplicates, and isolates the owner', () async {
    cloud.uid = 'owner';
    cloud.entries.addAll({
      'owner': {'existing'},
      'other': {'private'},
    });
    final fullStarted = Completer<void>();
    final fullRelease = Completer<void>();
    final pushStarted = Completer<void>();
    final pushRelease = Completer<void>();
    cloud.onSync = () async {
      fullStarted.complete();
      await fullRelease.future;
    };

    final sync = container.read(syncControllerProvider.notifier);
    final syncInFlight = sync.syncNow();
    await fullStarted.future;
    sync.runInBackground((_) async {
      pushStarted.complete();
      await pushRelease.future;
      cloud.entries['owner']!.add('queued write');
    });
    await pushStarted.future;
    final deletion = erase('owner');
    expect(container.read(personalDataDeletionProvider).isDeleting, isTrue);
    expect(await erase('owner'), isNull);
    expect(await sync.syncNow(), isFalse);
    sync.runInBackground(
      (_) async => fail('Started while deletion was active'),
    );
    expect(cloud.erasures, isEmpty);

    fullRelease.complete();
    expect(await syncInFlight, isTrue);
    expect(cloud.erasures, isEmpty);
    pushRelease.complete();
    expect(await deletion, contains('Mindspace Cloud'));
    expect(cloud.erasures, ['owner']);
    expect(cloud.erasedRecords, {'existing', 'queued write'});
    expect(cloud.entries['other'], {'private'});
    expect(localCounts(), everyElement(0));
    cloud.onSync = () async => expect(cloud.entries['owner'], isEmpty);
    expect(await sync.syncNow(), isTrue);
  });

  for (final (code, message) in [
    ('unavailable', 'Cloud deletion could not be confirmed'),
    ('permission-denied', 'Mindspace Cloud denied deletion'),
  ]) {
    test(
      '$code preserves local entries, reports failure, and pauses sync',
      () async {
        cloud.uid = 'owner';
        cloud.onErase = () async =>
            throw FirebaseException(plugin: 'cloud_firestore', code: code);
        expect(await erase('owner'), isNull);
        expect(localCounts(), everyElement(1));
        expect(
          container.read(personalDataDeletionProvider).error,
          contains(message),
        );
        expect(container.read(personalDataDeletionProvider).blocksSync, isTrue);
        expect(
          await container.read(syncControllerProvider.notifier).syncNow(),
          isFalse,
        );
      },
    );
  }

  test('partially completed cloud erase resumes only for the original account after restart', () async {
    cloud.uid = 'owner';
    cloud.entries.addAll({
      'owner': {'part 1', 'part 2'},
      'other': {'untouched'},
    });
    cloud.onErase = () async {
      cloud.entries['owner']!.remove('part 1');
      throw TimeoutException('Simulated loss of acknowledgement');
    };
    expect(await erase('owner'), isNull);
    expect(cloud.entries['owner'], {'part 2'});
    expect(localCounts(), everyElement(1));

    container.dispose();
    await prefs.reload();
    container = newContainer();
    expect(container.read(personalDataDeletionProvider).blocksSync, isTrue);
    cloud.uid = 'other';
    expect(await erase('other'), isNull);
    expect(cloud.erasures, ['owner']);
    expect(cloud.entries['other'], {'untouched'});

    cloud.uid = 'owner';
    cloud.onErase = null;
    expect(await erase('owner'), contains('Mindspace Cloud'));
    expect(cloud.erasedRecords, {'part 2'});
    expect(localCounts(), everyElement(0));
    expect(container.read(personalDataDeletionProvider).blocksSync, isFalse);
  });

  test(
    'an account switch after confirmation never starts cloud or local deletion',
    () async {
      cloud.uid = 'other';
      expect(await erase('owner'), isNull);
      expect(cloud.erasures, isEmpty);
      expect(localCounts(), everyElement(1));
    },
  );
}

class _Cloud implements FirestoreSyncService {
  String? uid;
  final erasures = <String>[];
  final entries = <String, Set<String>>{};
  final erasedRecords = <String>{};
  Future<void> Function()? onSync;
  Future<void> Function()? onErase;

  @override
  String? get currentUserId => uid;

  @override
  bool get isSignedIn => uid != null;

  @override
  Future<void> syncAll() async => onSync?.call();

  @override
  Future<void> clearAllRemoteData({required String expectedUid}) async {
    expect(expectedUid, uid);
    erasures.add(expectedUid);
    await onErase?.call();
    final owner = entries[expectedUid];
    if (owner != null) {
      erasedRecords.addAll(owner);
      owner.clear();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
