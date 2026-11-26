import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/app.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_onboarding_');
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

  testWidgets('First-time user sees onboarding, can swipe, and complete',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MindspaceApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Page 1
    expect(find.text('Find Your Calm'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    // Swipe to Page 2
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Reflect & Grow'), findsOneWidget);

    // Swipe to Page 3
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Your Space, Your Pace'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Enter local user name
    await tester.enterText(find.byType(TextFormField), 'Rahul');
    await tester.pump();

    // Tap Get Started -> navigates to Home & persists flag + name
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(prefs.getBool('mindspace_onboarding_done'), isTrue);
    expect(prefs.getString('mindspace_user_name'), 'Rahul');
    expect(find.text('Rahul ☀️'), findsOneWidget);
    expect(find.text('How are you feeling?'), findsOneWidget);
  });

  testWidgets('Skip button completes onboarding and navigates to Home',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MindspaceApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Find Your Calm'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(prefs.getBool('mindspace_onboarding_done'), isTrue);
    expect(find.text('How are you feeling?'), findsOneWidget);
  });

  testWidgets('Returning user bypasses onboarding directly to Home',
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

    expect(find.text('Find Your Calm'), findsNothing);
    expect(find.text('How are you feeling?'), findsOneWidget);
  });
}
