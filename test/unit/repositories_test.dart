import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/core/utils/validators.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/journal/data/repositories/journal_repository.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/mood/data/repositories/mood_repository.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';
import 'package:mindspace/features/thought_journal/data/repositories/thought_repository.dart';

void main() {
  late Directory tempDir;
  late Box<MoodEntry> moodBox;
  late Box<ThoughtEntry> thoughtBox;
  late Box<JournalEntry> journalBox;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_test_');
    Hive.init(tempDir.path);
    HiveDatabase.registerAdapters();
    moodBox = await Hive.openBox<MoodEntry>('test_mood_entries');
    thoughtBox = await Hive.openBox<ThoughtEntry>('test_thought_entries');
    journalBox = await Hive.openBox<JournalEntry>('test_journal_entries');
  });

  tearDown(() async {
    await moodBox.clear();
    await thoughtBox.clear();
    await journalBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('MoodRepository CRUD', () {
    test('saves, reads, updates, and deletes MoodEntry', () async {
      final repo = MoodRepository(box: moodBox);
      final entry = MoodEntry(
        id: 'm1',
        moodIndex: MoodLevel.good.storageIndex,
        emotionIndices: [ThoughtEmotion.uncertainty.storageIndex],
        note: 'Feeling steady',
        intensity: 6,
        createdAt: DateTime(2026, 11, 25, 9, 0),
      );

      await repo.save(entry);
      expect(repo.getAll().length, 1);
      expect(repo.getById('m1')?.mood, MoodLevel.good);

      final updated = entry.copyWith(moodIndex: MoodLevel.great.storageIndex);
      await repo.save(updated);
      expect(repo.getById('m1')?.mood, MoodLevel.great);

      await repo.delete('m1');
      expect(repo.getAll(), isEmpty);
    });
  });

  group('ThoughtRepository CRUD', () {
    test('saves, reads, counts triggers, and deletes ThoughtEntry', () async {
      final repo = ThoughtRepository(box: thoughtBox);
      final now = DateTime(2026, 11, 25, 14, 0);
      final t1 = ThoughtEntry(
        id: 't1',
        title: 'Job interview worry',
        thought: 'What if I freeze up?',
        triggerIndex: TriggerCategory.career.storageIndex,
        emotionIndex: ThoughtEmotion.fear.storageIndex,
        intensityBefore: 8,
        balancedThought: 'I have prepared well and can pause if needed.',
        intensityAfter: 4,
        createdAt: now,
        updatedAt: now,
      );

      await repo.save(t1);
      expect(repo.getAll().length, 1);
      expect(repo.getById('t1')?.hasReflection, isTrue);
      expect(repo.triggerCounts()[TriggerCategory.career], 1);

      await repo.delete('t1');
      expect(repo.getAll(), isEmpty);
    });
  });

  group('JournalRepository CRUD', () {
    test('saves, reads, and deletes JournalEntry', () async {
      final repo = JournalRepository(box: journalBox);
      final now = DateTime(2026, 11, 25, 21, 0);
      final j1 = JournalEntry(
        id: 'j1',
        content: 'Quiet evening walk helped clear my head.',
        gratitude: 'Warm tea and calm weather',
        createdAt: now,
        updatedAt: now,
      );

      await repo.save(j1);
      expect(repo.getAll().length, 1);
      expect(repo.getById('j1')?.gratitude, 'Warm tea and calm weather');

      await repo.delete('j1');
      expect(repo.getAll(), isEmpty);
    });
  });

  group('AppDateUtils & AppValidators', () {
    test('greetingForHour returns expected greetings', () {
      expect(AppDateUtils.greetingForHour(8), 'Good morning');
      expect(AppDateUtils.greetingForHour(14), 'Good afternoon');
      expect(AppDateUtils.greetingForHour(20), 'Good evening');
    });

    test('requiredField validates empty and non-empty text', () {
      expect(AppValidators.requiredField('', label: 'Title'), isNotNull);
      expect(AppValidators.requiredField('  ', label: 'Title'), isNotNull);
      expect(AppValidators.requiredField('Valid', label: 'Title'), isNull);
    });
  });
}
