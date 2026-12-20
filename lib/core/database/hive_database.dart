import 'package:hive_flutter/hive_flutter.dart';

import '../../features/habits/data/models/habit.dart';
import '../../features/habits/data/models/habit_completion.dart';
import '../../features/habits/data/models/sleep_entry.dart';
import '../../features/habits/data/repositories/habit_repository.dart';
import '../../features/journal/data/models/journal_entry.dart';
import '../../features/mood/data/models/mood_entry.dart';
import '../../features/thought_journal/data/models/thought_entry.dart';

/// Central Hive database initializer and box registry.
abstract final class HiveDatabase {
  static const String moodBoxName = 'mood_entries';
  static const String thoughtBoxName = 'thought_entries';
  static const String journalBoxName = 'journal_entries';
  static const String habitBoxName = 'habits';
  static const String habitCompletionBoxName = 'habit_completions';
  static const String sleepBoxName = 'sleep_entries';
  static const String localHabitBoxName = 'life_habits_v1';
  static const String localHabitCompletionBoxName = 'life_habit_entries_v1';
  static const String lifeDayBoxName = 'life_days_v1';
  static const String wellnessBoxName = 'life_wellness_v1';
  static const String productivityBoxName = 'life_productivity_v1';
  static const String financeBoxName = 'life_finance_v1';

  static Future<void> init({bool seedDefaultHabits = true}) async {
    await Hive.initFlutter();
    registerAdapters();
    await Future.wait([
      Hive.openBox<MoodEntry>(moodBoxName),
      Hive.openBox<ThoughtEntry>(thoughtBoxName),
      Hive.openBox<JournalEntry>(journalBoxName),
      Hive.openBox<Habit>(habitBoxName),
      Hive.openBox<HabitCompletion>(habitCompletionBoxName),
      Hive.openBox<SleepEntry>(sleepBoxName),
      openLifeBoxes(),
    ]);
    if (seedDefaultHabits) await HabitRepository().seedDefaultHabits();
  }

  static Future<void> openLifeBoxes() async {
    await Future.wait([
      Hive.openBox<Habit>(localHabitBoxName),
      Hive.openBox<HabitCompletion>(localHabitCompletionBoxName),
      Hive.openBox<Map>(lifeDayBoxName),
      Hive.openBox<Map>(wellnessBoxName),
      Hive.openBox<Map>(productivityBoxName),
      Hive.openBox<Map>(financeBoxName),
    ]);
  }

  static void registerAdapters() {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(MoodEntryAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ThoughtEntryAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(JournalEntryAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(HabitAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(HabitCompletionAdapter());
    }
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(SleepEntryAdapter());
    }
  }

  static Box<MoodEntry> get moodBox => Hive.box<MoodEntry>(moodBoxName);
  static Box<ThoughtEntry> get thoughtBox =>
      Hive.box<ThoughtEntry>(thoughtBoxName);
  static Box<JournalEntry> get journalBox =>
      Hive.box<JournalEntry>(journalBoxName);
  static Box<Habit> get habitBox => Hive.box<Habit>(habitBoxName);
  static Box<HabitCompletion> get habitCompletionBox =>
      Hive.box<HabitCompletion>(habitCompletionBoxName);
  static Box<SleepEntry> get sleepBox => Hive.box<SleepEntry>(sleepBoxName);
  static Box<Habit> get localHabitBox => Hive.box<Habit>(localHabitBoxName);
  static Box<HabitCompletion> get localHabitCompletionBox =>
      Hive.box<HabitCompletion>(localHabitCompletionBoxName);
  static Box<Map> get lifeDayBox => Hive.box<Map>(lifeDayBoxName);
  static Box<Map> get wellnessBox => Hive.box<Map>(wellnessBoxName);
  static Box<Map> get productivityBox => Hive.box<Map>(productivityBoxName);
  static Box<Map> get financeBox => Hive.box<Map>(financeBoxName);

  static Future<void> clearAllData() async {
    await Future.wait([
      moodBox.clear(),
      thoughtBox.clear(),
      journalBox.clear(),
      habitBox.clear(),
      habitCompletionBox.clear(),
      sleepBox.clear(),
      localHabitBox.clear(),
      localHabitCompletionBox.clear(),
      lifeDayBox.clear(),
      wellnessBox.clear(),
      productivityBox.clear(),
      financeBox.clear(),
    ]);
  }
}
