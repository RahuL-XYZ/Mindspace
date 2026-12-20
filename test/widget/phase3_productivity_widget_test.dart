import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/features/productivity/data/productivity_models.dart';
import 'package:mindspace/features/productivity/data/productivity_repository.dart';
import 'package:mindspace/features/productivity/presentation/screens/focus_timer_screen.dart';
import 'package:mindspace/features/productivity/presentation/screens/tasks_screen.dart';
import 'package:mindspace/features/productivity/providers/productivity_provider.dart';

void main() {
  late Directory tempDir;
  late ProductivityRepository repo;
  late DateTime today;
  late String key;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p3_widget_');
    Hive.init(tempDir.path);
    await HiveDatabase.openLifeBoxes();
    repo = ProductivityRepository(HiveDatabase.productivityBox);
    today = AppDateUtils.dateOnly(DateTime.now());
    key = AppDateUtils.dayKey(today);
    await repo.saveTask(
      TaskItem(
        id: 'task-1',
        title: 'Write daily review',
        dueDayKey: key,
        recurrence: TaskRecurrence.daily,
        createdAt: today,
      ),
    );
    final now = DateTime.now();
    await repo.saveActiveTimer(
      PersistedTimerState(
        kind: TimerKind.detox,
        label: 'Evening detox',
        totalSeconds: 1800,
        remainingSecondsAtSave: 1800,
        status: TimerStatus.running,
        startedOrResumedAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('TasksScreen displays recurring task and toggles day completion', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productivityRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: TasksScreen(day: today),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Write daily review'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byType(Checkbox).first);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(repo.getAllTasks().single.isCompletedOn(key), isTrue);
  });

  testWidgets('FocusTimerScreen renders persisted running state in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productivityRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const FocusTimerScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Evening detox'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Running (survives restart)'), findsOneWidget);
  });
}
