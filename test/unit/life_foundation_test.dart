import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/features/day/data/life_category.dart';
import 'package:mindspace/features/day/data/life_day.dart';
import 'package:mindspace/features/day/data/life_day_repository.dart';
import 'package:mindspace/features/habits/data/habit_progress.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/habit_schedule.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/habits/data/repositories/habit_repository.dart';
import 'package:mindspace/features/habits/providers/habits_provider.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/sync/providers/sync_provider.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';

void main() {
  HabitCompletion entry(
    Habit habit,
    DateTime date, {
    double? value,
    bool done = false,
    HabitDayOverride? status,
  }) => HabitCompletion(
    id: HabitRepository.completionKey(habit.id, date),
    habitId: habit.id,
    date: date,
    isCompleted: done,
    value: value,
    dayOverride: status,
  );

  test(
    'calendar keys cross month and year boundaries without normalization',
    () {
      expect(AppDateUtils.parseDay('2024-02-30'), isNull);
      expect(AppDateUtils.parseDay('2024-02-29'), DateTime(2024, 2, 29));
      expect(
        AppDateUtils.dayKey(
          AppDateUtils.addDays(DateTime(2025, 12, 31, 23), 1),
        ),
        '2026-01-01',
      );
    },
  );

  test('scheduled habit streaks skip rest days and keep earlier schedule revisions', () {
    final start = DateTime(2026, 3, 6);
    final after = DateTime(2026, 3, 9);
    final habit = Habit(
      id: 'read',
      name: 'Reading',
      createdAt: start,
      schedules: const [
        HabitSchedule(
          effectiveDay: '2026-03-06',
          startDay: '2026-03-06',
          category: LifeCategory.development,
          weekdays: {1, 5},
        ),
        HabitSchedule(
          effectiveDay: '2026-03-10',
          startDay: '2026-03-06',
          category: LifeCategory.development,
          weekdays: {2, 3},
        ),
      ],
    );
    final progress = HabitProgress(
      [habit],
      [
        entry(habit, start, done: true),
        entry(habit, after, status: HabitDayOverride.rest),
        entry(habit, DateTime(2026, 3, 10), done: true),
        entry(habit, DateTime(2026, 3, 11), status: HabitDayOverride.skipped),
      ],
      (_, _) => null,
    );
    expect(
      progress.on(habit, DateTime(2026, 3, 8)).state,
      HabitDayState.outsideSchedule,
    );
    expect(progress.totals(after).eligible, 0);
    expect(progress.streaks(habit, DateTime(2026, 3, 10)), (
      current: 2,
      best: 2,
    ));
    expect(progress.streaks(habit, DateTime(2026, 3, 11)), (
      current: 0,
      best: 2,
    ));
  });

  test('maximum goals distinguish missing, recorded zero, and a value over the limit', () {
    final day = DateTime(2026, 3, 6);
    final habit = Habit(
      id: 'social',
      name: 'Screen time',
      createdAt: day,
      schedules: const [
        HabitSchedule(
          effectiveDay: '2026-03-06',
          startDay: '2026-03-06',
          category: LifeCategory.digital,
          measure: HabitMeasure.duration,
          maximum: true,
          target: 30,
          metric: HabitMetric.screenTime,
        ),
      ],
    );
    final yesterday = AppDateUtils.addDays(day, 1);
    final earlier = AppDateUtils.addDays(day, 2);
    final progress = HabitProgress(
      [habit],
      [],
      (_, date) => date == yesterday
          ? 0
          : date == earlier
          ? 45
          : null,
    );
    expect(progress.totals(day).unknown, 1);
    expect(progress.on(habit, day).value, isNull);
    expect(progress.on(habit, yesterday).state, HabitDayState.completed);
    expect(progress.on(habit, earlier).state, HabitDayState.incomplete);
  });

  group('existing and new Hive data', () {
    late Directory storage;

    setUp(() async {
      storage = await Directory.systemTemp.createTemp('mindspace-life-test-');
      Hive.init(storage.path);
    });

    tearDown(() async {
      await Hive.close();
      await storage.delete(recursive: true);
    });

    test('reads pre-upgrade adapter bytes and excludes local changes from Firestore inputs', () async {
      Hive.registerAdapter(_LegacyHabitAdapter());
      Hive.registerAdapter(_LegacyCompletionAdapter());
      final habits = await Hive.openBox<Habit>(HiveDatabase.habitBoxName);
      final completions = await Hive.openBox<HabitCompletion>(
        HiveDatabase.habitCompletionBoxName,
      );
      final date = DateTime(2025, 8, 11);
      final habit = Habit(id: 'old', name: 'Legacy habit', createdAt: date);
      final completed = entry(habit, date, done: true);
      await habits.put(habit.id, habit);
      await completions.put(completed.id, completed);
      await Hive.close();
      Hive.registerAdapter(HabitAdapter(), override: true);
      Hive.registerAdapter(HabitCompletionAdapter(), override: true);
      HiveDatabase.registerAdapters();
      await Future.wait([
        Hive.openBox<Habit>(HiveDatabase.habitBoxName),
        Hive.openBox<HabitCompletion>(HiveDatabase.habitCompletionBoxName),
        Hive.openBox<MoodEntry>(HiveDatabase.moodBoxName),
        Hive.openBox<JournalEntry>(HiveDatabase.journalBoxName),
        Hive.openBox<ThoughtEntry>(HiveDatabase.thoughtBoxName),
        Hive.openBox<SleepEntry>(HiveDatabase.sleepBoxName),
        HiveDatabase.openLifeBoxes(),
      ]);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final local = container.read(habitRepositoryProvider);
      expect(local.getHabitById(habit.id)?.schedules, isEmpty);
      expect(local.completionById(completed.id)?.isCompleted, isTrue);
      await local.saveLocalHabit(habit.copyWith(name: 'Private label'));
      await local.saveLocalHabit(
        Habit(id: 'new', name: 'Local only', createdAt: date),
      );
      await local.saveCompletion(entry(habit, date, value: 12), local: true);
      expect(local.getAllHabits(), hasLength(2));
      expect(local.completionById(completed.id)?.value, 12);
      final cloudInput = container
          .read(firestoreSyncServiceProvider)
          .habitRepository;
      expect(cloudInput.getAllHabits().single.name, 'Legacy habit');
      expect(cloudInput.getAllCompletions().single.value, isNull);
      expect(cloudInput.getAllCompletions().single.isCompleted, isTrue);
    });

    test('concurrent log and draft writes survive a storage reopen', () async {
      final box = await Hive.openBox<Map>(HiveDatabase.lifeDayBoxName);
      final repository = LifeDayRepository(box);
      final day = AppDateUtils.dayKey(DateTime(2026, 3, 6));
      await Future.wait([
        repository.update(
          day,
          (record) => record.copyWith(
            water: [WaterEntry('glass', 250, DateTime.utc(2026, 3, 6, 8))],
          ),
        ),
        repository.update(
          day,
          (record) => record.copyWith(
            priorities: const [DailyPriority('plan', 'Read', completed: true)],
            metrics: const {DayMetric.screenTime: 0},
          ),
        ),
        repository.update(
          day,
          (record) => record.copyWith(
            checkIns: const {
              CheckInPeriod.morning: CheckInDraft(
                answers: {'intention': 'Walk outside'},
              ),
              CheckInPeriod.evening: CheckInDraft(
                skipped: {'screenTime'},
                completed: true,
              ),
            },
          ),
        ),
      ]);
      await box.close();
      final reopened = LifeDayRepository(
        await Hive.openBox<Map>(HiveDatabase.lifeDayBoxName),
      );
      final restored = reopened.read(day);
      expect(restored.waterMl, 250);
      expect(restored.completedPriorities, 1);
      expect(restored.metrics[DayMetric.screenTime], 0);
      expect(
        restored.checkIn(CheckInPeriod.morning).answers['intention'],
        'Walk outside',
      );
      expect(restored.checkIn(CheckInPeriod.evening).completed, isTrue);
      expect(
        restored.checkIn(CheckInPeriod.evening).skipped,
        contains('screenTime'),
      );
      await expectLater(
        reopened.update(
          day,
          (record) => record.copyWith(
            priorities: const [
              DailyPriority('a', 'One'),
              DailyPriority('b', 'Two'),
              DailyPriority('c', 'Three'),
              DailyPriority('d', 'Four'),
            ],
          ),
        ),
        throwsArgumentError,
      );
      expect(reopened.read(day).priorities.single.title, 'Read');
    });
  });
}

class _LegacyHabitAdapter extends TypeAdapter<Habit> {
  @override
  int get typeId => 3;

  @override
  Habit read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, Habit habit) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(habit.id)
      ..writeByte(1)
      ..write(habit.name)
      ..writeByte(2)
      ..write(habit.isActive)
      ..writeByte(3)
      ..write(habit.createdAt);
  }
}

class _LegacyCompletionAdapter extends TypeAdapter<HabitCompletion> {
  @override
  int get typeId => 4;

  @override
  HabitCompletion read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, HabitCompletion entry) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(entry.id)
      ..writeByte(1)
      ..write(entry.habitId)
      ..writeByte(2)
      ..write(entry.date)
      ..writeByte(3)
      ..write(entry.isCompleted);
  }
}
