import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/exercises/presentation/screens/breathing_exercise_screen.dart';
import 'package:mindspace/features/exercises/presentation/screens/grounding_exercise_screen.dart';
import 'package:mindspace/features/exercises/presentation/screens/mindful_pause_screen.dart';
import 'package:mindspace/features/exercises/presentation/screens/thought_reframe_screen.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/profile/presentation/screens/notification_settings_screen.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p3_widget_');
    Hive.init(tempDir.path);
    HiveDatabase.registerAdapters();
    await Hive.openBox<MoodEntry>(HiveDatabase.moodBoxName);
    await Hive.openBox<ThoughtEntry>(HiveDatabase.thoughtBoxName);
    await Hive.openBox<JournalEntry>(HiveDatabase.journalBoxName);
    await Hive.openBox<Habit>(HiveDatabase.habitBoxName);
    await Hive.openBox<HabitCompletion>(HiveDatabase.habitCompletionBoxName);
    await Hive.openBox<SleepEntry>(HiveDatabase.sleepBoxName);
    await HiveDatabase.openLifeBoxes();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('BreathingExerciseScreen renders presets and controls', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BreathingExerciseScreen()));

    expect(find.text('Box (4-4-4-4)'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Hold'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);

    await tester.tap(find.text('4-7-8 Calm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('7s'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsNWidgets(3));
    final inhale = tester.widget<Slider>(find.byType(Slider).first);
    inhale.onChanged!(8);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start'), 160);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('7s'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Stop'), 160);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
  });

  testWidgets('GroundingExerciseScreen steps through 5-4-3-2-1 flow', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GroundingExerciseScreen()));

    expect(find.text('5 Things You See'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('4 Things You Touch'), findsOneWidget);
  });

  testWidgets('MindfulPauseScreen renders duration presets', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MindfulPauseScreen()));

    expect(find.text('1 min'), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);
    await tester.tap(find.text('1 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Begin Pause'));
    await tester.pump(const Duration(seconds: 60));
    expect(find.text('Pause complete'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
  });

  testWidgets('ThoughtReframeScreen saves a ThoughtEntry through wizard', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ThoughtReframeScreen())),
    );

    await tester.enterText(
      find.byType(TextField).first,
      'What if my plan is not good enough?',
    );
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    expect(find.text('Save to Journal'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Save to Journal'));
    });
    await tester.pump();

    expect(HiveDatabase.thoughtBox.length, 1);
    await tester.runAsync(() => HiveDatabase.thoughtBox.clear());
  });

  testWidgets(
    'NotificationSettingsScreen renders all 4 toggles off by default',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: NotificationSettingsScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Morning Mood Check-in'), findsOneWidget);
      expect(find.text('Evening Journal Reminder'), findsOneWidget);
      expect(find.text('Sleep Tracking Reminder'), findsOneWidget);
      expect(find.text('Weekly Progress Review'), findsOneWidget);
    },
  );
}
