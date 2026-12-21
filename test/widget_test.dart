import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/app.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/theme/app_colors.dart';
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
    tempDir = await Directory.systemTemp.createTemp('mindspace_theme_test_');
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

  testWidgets('ThemeMode switches and persists via SettingsNotifier', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mindspace_onboarding_done': true});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MindspaceApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify MindspaceColors ThemeExtension is attached
    final element = tester.element(find.byType(Navigator).first);
    expect(Theme.of(element).extension<MindspaceColors>(), isNotNull);

    // Navigate to Profile & switch to Dark Mode
    await tester.tap(find.byTooltip('Open profile'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Dark'), 140);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final darkElement = tester.element(find.byType(Navigator).first);
    expect(Theme.of(darkElement).brightness, Brightness.dark);
    expect(prefs.getInt('mindspace_theme_mode'), ThemeMode.dark.index);

    // Switch to Light Mode
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    final lightElement = tester.element(find.byType(Navigator).first);
    expect(Theme.of(lightElement).brightness, Brightness.light);
    expect(prefs.getInt('mindspace_theme_mode'), ThemeMode.light.index);
  });
}
