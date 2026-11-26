import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/app.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/widgets/mood_selector.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';
import 'package:mindspace/features/thought_journal/presentation/screens/thought_form_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_widget_test_');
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

  testWidgets('MoodSelector renders all 5 moods and triggers callback',
      (tester) async {
    MoodLevel? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoodSelector(
            selectedMood: null,
            onSelected: (m) => selected = m,
          ),
        ),
      ),
    );

    expect(find.text('Great'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Okay'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Anxious'), findsOneWidget);

    await tester.tap(find.text('Good'));
    expect(selected, MoodLevel.good);
  });

  testWidgets('MindspaceApp renders Home and navigates across all 5 tabs',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'mindspace_onboarding_done': true,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MindspaceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('How are you feeling?'), findsOneWidget);

    await tester.tap(find.byTooltip('Journal'));
    await tester.pumpAndSettle();
    expect(find.text('Thought Journal'), findsOneWidget);

    await tester.tap(find.byTooltip('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('No insights for this period'), findsOneWidget);

    await tester.tap(find.byTooltip('Exercises'));
    await tester.pumpAndSettle();
    expect(find.text('Calm Your Mind'), findsOneWidget);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
  });

  testWidgets('ThoughtFormScreen validates required fields', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ThoughtFormScreen(isQuickCapture: true),
        ),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Thought title is required'), findsOneWidget);
    expect(find.text('Thought description is required'), findsOneWidget);
  });
}
