import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/habits/data/repositories/habit_repository.dart';
import 'package:mindspace/features/habits/data/repositories/sleep_repository.dart';
import 'package:mindspace/features/insights/providers/insights_provider.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';

void main() {
  late Directory tempDir;
  late Box<Habit> habitBox;
  late Box<HabitCompletion> completionBox;
  late Box<SleepEntry> sleepBox;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p2_test_');
    Hive.init(tempDir.path);
    HiveDatabase.registerAdapters();
    habitBox = await Hive.openBox<Habit>('p2_habits');
    completionBox = await Hive.openBox<HabitCompletion>('p2_habit_completions');
    sleepBox = await Hive.openBox<SleepEntry>('p2_sleep_entries');
  });

  tearDown(() async {
    await habitBox.clear();
    await completionBox.clear();
    await sleepBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SleepRepository CRUD', () {
    test('calculates overnight duration and persists SleepEntry', () async {
      final repo = SleepRepository(box: sleepBox);
      final bed = DateTime(2026, 11, 25, 23, 0);
      final wake = DateTime(2026, 11, 26, 7, 30);
      final duration = SleepEntry.calculateDurationHours(bed, wake);
      expect(duration, 8.5);

      final entry = SleepEntry(
        id: 's1',
        sleepTime: bed,
        wakeTime: wake,
        duration: duration,
        quality: 4,
        date: DateTime(2026, 11, 26),
      );
      await repo.save(entry);
      expect(repo.getAll().length, 1);
      expect(repo.getById('s1')?.quality, 4);

      await repo.delete('s1');
      expect(repo.getAll(), isEmpty);
    });
  });

  group('HabitRepository CRUD & Streaks', () {
    test('seeds default habits, toggles completion, and computes streak',
        () async {
      final repo = HabitRepository(
        habitBox: habitBox,
        completionBox: completionBox,
      );
      await repo.seedDefaultHabits();
      expect(repo.getAllHabits().length, 6);

      final habitId = repo.getAllHabits().first.id;
      final today = DateTime(2026, 11, 26);
      final yesterday = DateTime(2026, 11, 25);

      await repo.toggleCompletion(habitId, yesterday);
      await repo.toggleCompletion(habitId, today);
      expect(repo.isCompletedOn(habitId, today), isTrue);
      expect(repo.currentStreak(habitId, referenceDate: today), 2);

      await repo.deleteHabit(habitId);
      expect(repo.getAllHabits().length, 5);
    });
  });

  group('InsightsCalculator', () {
    test('computes mood distribution, trigger stats, and honest insights', () {
      final now = DateTime(2026, 11, 26, 10, 0);
      final moods = [
        MoodEntry(
          id: 'm1',
          moodIndex: MoodLevel.good.storageIndex,
          emotionIndices: [ThoughtEmotion.stress.storageIndex],
          intensity: 5,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
        MoodEntry(
          id: 'm2',
          moodIndex: MoodLevel.great.storageIndex,
          emotionIndices: const [],
          intensity: 4,
          createdAt: now,
        ),
      ];
      final thoughts = [
        ThoughtEntry(
          id: 't1',
          title: 'Deadline worry',
          thought: 'Behind on tasks',
          triggerIndex: TriggerCategory.career.storageIndex,
          emotionIndex: ThoughtEmotion.stress.storageIndex,
          intensityBefore: 8,
          balancedThought: 'Break it into small steps',
          intensityAfter: 4,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final data = InsightsCalculator.compute(
        moods: moods,
        thoughts: thoughts,
        journals: const [],
        sleepEntries: const [],
        range: InsightsRange.week,
        now: now,
      );

      expect(data.totalThoughts, 1);
      expect(data.reframedCount, 1);
      expect(data.averageIntensityBefore, 8.0);
      expect(data.averageIntensityAfter, 4.0);
      expect(data.moodDistribution[MoodLevel.good], 1);
      expect(data.moodDistribution[MoodLevel.great], 1);
      expect(data.triggerFrequencies[TriggerCategory.career], 1);
      expect(data.insightMessages, isNotEmpty);
    });
  });
}
