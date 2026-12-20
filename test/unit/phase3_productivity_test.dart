import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/productivity/data/productivity_models.dart';
import 'package:mindspace/features/productivity/data/productivity_repository.dart';

void main() {
  late Directory tempDir;
  late Box<Map> box;
  late ProductivityRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p3_');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map>(HiveDatabase.productivityBoxName);
    repo = ProductivityRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('recurring tasks generate stable per-day occurrence IDs', () async {
    final start = DateTime(2026, 12, 18); // Friday
    var task = TaskItem(
      id: 't-1',
      title: 'Plan tomorrow',
      dueDayKey: '2026-12-18',
      recurrence: TaskRecurrence.weekdays,
      createdAt: start,
    );

    expect(task.occurrenceIdForDay('2026-12-18'), 't-1::2026-12-18');
    expect(task.occurrenceIdForDay('2026-12-21'), 't-1::2026-12-21');
    expect(task.isScheduledOn(DateTime(2026, 12, 18)), isTrue); // Fri
    expect(task.isScheduledOn(DateTime(2026, 12, 19)), isFalse); // Sat
    expect(task.isScheduledOn(DateTime(2026, 12, 21)), isTrue); // Mon

    task = task.toggleCompletionForDay('2026-12-18');
    expect(task.isCompletedOn('2026-12-18'), isTrue);
    expect(task.isCompletedOn('2026-12-21'), isFalse);

    await repo.saveTask(task);
    final loaded = repo.getAllTasks().single;
    expect(loaded.isCompletedOn('2026-12-18'), isTrue);
    expect(loaded.isCompletedOn('2026-12-21'), isFalse);
  });

  test('persisted timer resumes accurately after pause and restart', () async {
    final t0 = DateTime(2026, 12, 20, 10, 0, 0);
    final running = PersistedTimerState(
      kind: TimerKind.focus,
      label: 'Deep work',
      totalSeconds: 1500,
      remainingSecondsAtSave: 1500,
      status: TimerStatus.running,
      startedOrResumedAt: t0,
      updatedAt: t0,
    );
    await repo.saveActiveTimer(running);

    // Simulate app restart after 10 minutes
    await box.close();
    box = await Hive.openBox<Map>(HiveDatabase.productivityBoxName);
    repo = ProductivityRepository(box);

    final afterTenMin = t0.add(const Duration(minutes: 10));
    final reloaded = repo.getActiveTimer()!.recover(afterTenMin);
    expect(reloaded.status, TimerStatus.running);
    expect(reloaded.effectiveRemainingSeconds(afterTenMin), 900);

    // Pause at +10m, then resume at +20m: remaining stays 900s!
    final paused = reloaded.pause(afterTenMin);
    expect(paused.status, TimerStatus.paused);
    expect(paused.remainingSecondsAtSave, 900);

    final resumed = paused.resume(t0.add(const Duration(minutes: 20)));
    expect(
      resumed.effectiveRemainingSeconds(t0.add(const Duration(minutes: 25))),
      600,
    );

    // After total duration elapses, recover marks completed.
    final completed = resumed.recover(t0.add(const Duration(minutes: 40)));
    expect(completed.status, TimerStatus.completed);
    expect(completed.effectiveRemainingSeconds(t0.add(const Duration(minutes: 40))), 0);
  });

  test('manual digital usage logs validate and scope by day', () async {
    await expectLater(
      repo.saveUsage(
        DigitalUsageEntry(
          id: 'bad',
          dayKey: '2026-12-20',
          category: UsageCategory.social,
          label: '   ',
          minutes: 30,
          recordedAt: DateTime(2026, 12, 20),
        ),
      ),
      throwsArgumentError,
    );

    await repo.saveUsage(
      DigitalUsageEntry(
        id: 'u1',
        dayKey: '2026-12-20',
        category: UsageCategory.video,
        label: 'YouTube',
        minutes: 45,
        recordedAt: DateTime(2026, 12, 20, 20),
      ),
    );
    await repo.saveUsage(
      DigitalUsageEntry(
        id: 'u2',
        dayKey: '2026-12-19',
        category: UsageCategory.social,
        label: 'Instagram',
        minutes: 20,
        recordedAt: DateTime(2026, 12, 19, 21),
      ),
    );

    final todayUsage = repo.getUsageForDay('2026-12-20');
    expect(todayUsage, hasLength(1));
    expect(todayUsage.single.label, 'YouTube');
    expect(todayUsage.single.minutes, 45);
  });

  test('goals, books, learning, and challenges persist cleanly', () async {
    await repo.saveGoal(
      const GoalItem(
        id: 'g1',
        title: 'Build habit',
        targetValue: 30,
        currentValue: 12,
        unit: 'days',
      ),
    );
    await repo.saveBook(
      BookItem(
        id: 'b1',
        title: 'Deep Work',
        author: 'Cal Newport',
        totalPages: 300,
        currentPage: 150,
        updatedAt: DateTime(2026, 12, 20),
      ),
    );
    await repo.saveLearning(
      LearningEntry(
        id: 'l1',
        dayKey: '2026-12-20',
        topic: 'Riverpod',
        minutes: 40,
        recordedAt: DateTime(2026, 12, 20),
      ),
    );
    final ch = const ChallengeItem(
      id: 'c1',
      title: 'No doomscroll',
      startDayKey: '2026-12-20',
      durationDays: 7,
    ).toggleDay('2026-12-20');
    await repo.saveChallenge(ch);

    expect(repo.getGoals().single.progress, closeTo(0.4, 0.001));
    expect(repo.getBooks().single.progress, closeTo(0.5, 0.001));
    expect(repo.getLearningEntries().single.topic, 'Riverpod');
    expect(repo.getChallenges().single.completedCount, 1);
  });
}
