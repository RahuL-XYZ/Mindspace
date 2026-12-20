import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../habits/data/habit_progress.dart';
import '../../habits/data/models/habit_schedule.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/providers/sleep_provider.dart';
import '../../journal/providers/journal_provider.dart';
import '../../mood/providers/mood_provider.dart';
import '../../thought_journal/providers/thought_provider.dart';
import '../data/life_day.dart';
import 'life_day_provider.dart';

final habitProgressProvider = Provider<HabitProgress>((ref) {
  final habits = ref.watch(habitListProvider);
  final entries = ref.watch(habitCompletionsProvider);
  final journal = ref.watch(journalListProvider);
  final sleep = ref.watch(sleepListProvider);
  final journalCounts = <String, int>{};
  for (final entry in journal) {
    final key = AppDateUtils.dayKey(entry.createdAt);
    journalCounts.update(key, (value) => value + 1, ifAbsent: () => 1);
  }
  final sleepHours = <String, double>{};
  for (final entry in sleep) {
    sleepHours.putIfAbsent(
      AppDateUtils.dayKey(entry.date),
      () => entry.duration,
    );
  }
  ref.watch(lifeDayRevisionProvider);
  final days = ref.watch(lifeDayRepositoryProvider);
  final cache = <String, LifeDay>{};
  return HabitProgress(habits, entries, (metric, date) {
    final key = AppDateUtils.dayKey(date);
    final day = cache.putIfAbsent(key, () => days.read(key));
    return switch (metric) {
      HabitMetric.water => day.waterMl?.toDouble(),
      HabitMetric.activity => day.metrics[DayMetric.activity]?.toDouble(),
      HabitMetric.sunlight => day.metrics[DayMetric.sunlight]?.toDouble(),
      HabitMetric.focus => day.metrics[DayMetric.focus]?.toDouble(),
      HabitMetric.screenTime => day.metrics[DayMetric.screenTime]?.toDouble(),
      HabitMetric.priorities =>
        day.priorities.isEmpty ? null : day.completedPriorities.toDouble(),
      HabitMetric.journal => journalCounts[key]?.toDouble(),
      HabitMetric.sleep => sleepHours[key],
    };
  });
});

final dayRecordsProvider = Provider.autoDispose.family((Ref ref, String key) {
  return (
    moods: ref
        .watch(moodListProvider)
        .where((entry) => AppDateUtils.dayKey(entry.createdAt) == key)
        .toList(),
    sleep: ref
        .watch(sleepListProvider)
        .where((entry) => AppDateUtils.dayKey(entry.date) == key)
        .toList(),
    journals: ref
        .watch(journalListProvider)
        .where((entry) => AppDateUtils.dayKey(entry.createdAt) == key)
        .toList(),
    thoughts: ref
        .watch(thoughtListProvider)
        .where((entry) => AppDateUtils.dayKey(entry.createdAt) == key)
        .toList(),
  );
});
