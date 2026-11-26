import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/habits/presentation/screens/habits_screen.dart';
import 'package:mindspace/features/habits/presentation/screens/sleep_tracker_screen.dart';
import 'package:mindspace/features/insights/presentation/screens/insights_screen.dart';
import 'package:mindspace/features/insights/presentation/widgets/date_range_selector.dart';
import 'package:mindspace/features/insights/providers/insights_provider.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p2_widget_');
    Hive.init(tempDir.path);
    HiveDatabase.registerAdapters();
    await Hive.openBox<MoodEntry>(HiveDatabase.moodBoxName);
    await Hive.openBox<ThoughtEntry>(HiveDatabase.thoughtBoxName);
    await Hive.openBox<JournalEntry>(HiveDatabase.journalBoxName);
    await Hive.openBox<Habit>(HiveDatabase.habitBoxName);
    await Hive.openBox<HabitCompletion>(HiveDatabase.habitCompletionBoxName);
    await Hive.openBox<SleepEntry>(HiveDatabase.sleepBoxName);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('DateRangeSelector renders options and notifies selection',
      (tester) async {
    InsightsRange? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DateRangeSelector(
            selected: InsightsRange.month,
            onSelected: (r) => chosen = r,
          ),
        ),
      ),
    );

    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('This Month'), findsOneWidget);
    await tester.tap(find.text('This Week'));
    expect(chosen, InsightsRange.week);
  });

  testWidgets('InsightsScreen renders analytics when data exists',
      (tester) async {
    final moodBox = HiveDatabase.moodBox;
    await tester.runAsync(() async {
      await moodBox.put(
        'm_test',
        MoodEntry(
          id: 'm_test',
          moodIndex: MoodLevel.good.storageIndex,
          emotionIndices: const [],
          intensity: 6,
          createdAt: DateTime.now(),
        ),
      );
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: InsightsScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mood Distribution'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Mood Trend'), findsOneWidget);
    await tester.runAsync(() => moodBox.clear());
  });

  testWidgets('SleepTrackerScreen and HabitsScreen render cleanly',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SleepTrackerScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Save Sleep Log'), findsOneWidget);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: HabitsScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Habit Tracker'), findsOneWidget);
  });
}
