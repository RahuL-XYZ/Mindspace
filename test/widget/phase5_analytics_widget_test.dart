import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/insights/presentation/screens/life_reports_screen.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p5_widget_');
    Hive.init(tempDir.path);
    HiveDatabase.registerAdapters();
    await Future.wait([
      Hive.openBox<MoodEntry>(HiveDatabase.moodBoxName),
      Hive.openBox<JournalEntry>(HiveDatabase.journalBoxName),
      Hive.openBox<SleepEntry>(HiveDatabase.sleepBoxName),
      HiveDatabase.openLifeBoxes(),
    ]);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('LifeReportsScreen renders period chips and missing-data labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const LifeReportsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Life reports'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Quarterly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('No data'), findsWidgets);
    expect(find.text('Life balance'), findsOneWidget);
  });
}
