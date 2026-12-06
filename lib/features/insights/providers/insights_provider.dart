import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../habits/data/models/sleep_entry.dart';
import '../../habits/providers/sleep_provider.dart';
import '../../journal/data/models/journal_entry.dart';
import '../../journal/providers/journal_provider.dart';
import '../../mood/data/models/mood_entry.dart';
import '../../mood/providers/mood_provider.dart';
import '../../thought_journal/data/models/thought_entry.dart';
import '../../thought_journal/providers/thought_provider.dart';

enum InsightsRange {
  week('This Week', 7),
  month('This Month', 30),
  threeMonths('3 Months', 90),
  allTime('All Time', null),
  custom('Custom', null);

  const InsightsRange(this.label, this.days);

  final String label;
  final int? days;
}

class MoodTrendPoint {
  const MoodTrendPoint({required this.date, required this.averageScore});

  final DateTime date;
  final double averageScore;
}

class TriggerIntensityStat {
  const TriggerIntensityStat({
    required this.trigger,
    required this.count,
    required this.avgBefore,
    this.avgAfter,
  });

  final TriggerCategory trigger;
  final int count;
  final double avgBefore;
  final double? avgAfter;
}

class InsightsData {
  const InsightsData({
    required this.totalThoughts,
    required this.reframedCount,
    required this.averageIntensityBefore,
    required this.averageIntensityAfter,
    required this.moodCheckinCount,
    required this.consistencyPercent,
    required this.moodDistribution,
    required this.moodTrend,
    required this.emotionFrequencies,
    required this.triggerFrequencies,
    required this.triggerStats,
    required this.thisWeekAvgMood,
    required this.lastWeekAvgMood,
    required this.averageSleepHours,
    required this.averageSleepQuality,
    required this.insightMessages,
  });

  final int totalThoughts;
  final int reframedCount;
  final double? averageIntensityBefore;
  final double? averageIntensityAfter;
  final int moodCheckinCount;
  final int consistencyPercent;
  final Map<MoodLevel, int> moodDistribution;
  final List<MoodTrendPoint> moodTrend;
  final Map<ThoughtEmotion, int> emotionFrequencies;
  final Map<TriggerCategory, int> triggerFrequencies;
  final List<TriggerIntensityStat> triggerStats;
  final double? thisWeekAvgMood;
  final double? lastWeekAvgMood;
  final double? averageSleepHours;
  final double? averageSleepQuality;
  final List<String> insightMessages;

  bool get hasAnyData =>
      totalThoughts > 0 || moodCheckinCount > 0 || averageSleepHours != null;
}

/// Pure, deterministic analytics calculator operating only on stored user data.
abstract final class InsightsCalculator {
  static InsightsData compute({
    required List<MoodEntry> moods,
    required List<ThoughtEntry> thoughts,
    required List<JournalEntry> journals,
    required List<SleepEntry> sleepEntries,
    required InsightsRange range,
    DateTimeRange? customRange,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final today = AppDateUtils.dateOnly(referenceNow);

    DateTime? start;
    DateTime end = today.add(const Duration(days: 1));
    if (range == InsightsRange.custom && customRange != null) {
      start = AppDateUtils.dateOnly(customRange.start);
      end = AppDateUtils.dateOnly(customRange.end).add(const Duration(days: 1));
    } else if (range.days != null) {
      start = today.subtract(Duration(days: range.days! - 1));
    }

    bool inRange(DateTime dt) {
      if (start != null && dt.isBefore(start)) return false;
      if (!dt.isBefore(end)) return false;
      return true;
    }

    final filteredMoods = moods.where((m) => inRange(m.createdAt)).toList();
    final filteredThoughts = thoughts
        .where((t) => inRange(t.createdAt))
        .toList();
    final filteredJournals = journals
        .where((j) => inRange(j.createdAt))
        .toList();
    final filteredSleep = sleepEntries.where((s) => inRange(s.date)).toList();

    // Consistency: unique days with any entry divided by total days in window.
    final activeDays = <DateTime>{
      for (final m in filteredMoods) AppDateUtils.dateOnly(m.createdAt),
      for (final t in filteredThoughts) AppDateUtils.dateOnly(t.createdAt),
      for (final j in filteredJournals) AppDateUtils.dateOnly(j.createdAt),
    };
    final totalDaysInWindow = start != null
        ? end.difference(start).inDays.clamp(1, 3650)
        : (activeDays.isEmpty ? 1 : 30);
    final consistencyPercent = ((activeDays.length / totalDaysInWindow) * 100)
        .round()
        .clamp(0, 100);

    // Intensity averages.
    final avgBefore = filteredThoughts.isEmpty
        ? null
        : filteredThoughts
                  .map((t) => t.intensityBefore)
                  .reduce((a, b) => a + b) /
              filteredThoughts.length;
    final withAfter = filteredThoughts
        .where((t) => t.intensityAfter != null)
        .toList();
    final avgAfter = withAfter.isEmpty
        ? null
        : withAfter.map((t) => t.intensityAfter!).reduce((a, b) => a + b) /
              withAfter.length;

    // Mood distribution.
    final moodDistribution = <MoodLevel, int>{
      for (final m in MoodLevel.values) m: 0,
    };
    for (final entry in filteredMoods) {
      moodDistribution[entry.mood] = (moodDistribution[entry.mood] ?? 0) + 1;
    }

    // Mood trend grouped by day ascending.
    final moodsByDay = <DateTime, List<MoodEntry>>{};
    for (final entry in filteredMoods) {
      final d = AppDateUtils.dateOnly(entry.createdAt);
      moodsByDay.putIfAbsent(d, () => []).add(entry);
    }
    final sortedDays = moodsByDay.keys.toList()..sort();
    final moodTrend = [
      for (final d in sortedDays)
        MoodTrendPoint(
          date: d,
          averageScore:
              moodsByDay[d]!.map((e) => e.mood.score).reduce((a, b) => a + b) /
              moodsByDay[d]!.length,
        ),
    ];

    // Emotion frequency (from thoughts + mood emotions).
    final emotionFrequencies = <ThoughtEmotion, int>{};
    for (final t in filteredThoughts) {
      emotionFrequencies[t.emotion] = (emotionFrequencies[t.emotion] ?? 0) + 1;
    }
    for (final m in filteredMoods) {
      for (final idx in m.emotionIndices) {
        final emotion = ThoughtEmotion.fromIndex(idx);
        emotionFrequencies[emotion] = (emotionFrequencies[emotion] ?? 0) + 1;
      }
    }

    // Trigger frequency & intensity stats.
    final thoughtsByTrigger = <TriggerCategory, List<ThoughtEntry>>{};
    for (final t in filteredThoughts) {
      thoughtsByTrigger.putIfAbsent(t.trigger, () => []).add(t);
    }
    final triggerFrequencies = <TriggerCategory, int>{
      for (final entry in thoughtsByTrigger.entries)
        entry.key: entry.value.length,
    };
    final triggerStats = thoughtsByTrigger.entries.map((e) {
      final items = e.value;
      final before =
          items.map((t) => t.intensityBefore).reduce((a, b) => a + b) /
          items.length;
      final afterItems = items.where((t) => t.intensityAfter != null).toList();
      final after = afterItems.isEmpty
          ? null
          : afterItems.map((t) => t.intensityAfter!).reduce((a, b) => a + b) /
                afterItems.length;
      return TriggerIntensityStat(
        trigger: e.key,
        count: items.length,
        avgBefore: before,
        avgAfter: after,
      );
    }).toList()..sort((a, b) => b.count.compareTo(a.count));

    // Week-over-week mood comparison (using all moods relative to today).
    final thisWeekStart = today.subtract(const Duration(days: 6));
    final lastWeekStart = today.subtract(const Duration(days: 13));
    final thisWeekMoods = moods
        .where((m) => !m.createdAt.isBefore(thisWeekStart))
        .toList();
    final lastWeekMoods = moods
        .where(
          (m) =>
              !m.createdAt.isBefore(lastWeekStart) &&
              m.createdAt.isBefore(thisWeekStart),
        )
        .toList();
    final thisWeekAvg = thisWeekMoods.isEmpty
        ? null
        : thisWeekMoods.map((m) => m.mood.score).reduce((a, b) => a + b) /
              thisWeekMoods.length;
    final lastWeekAvg = lastWeekMoods.isEmpty
        ? null
        : lastWeekMoods.map((m) => m.mood.score).reduce((a, b) => a + b) /
              lastWeekMoods.length;

    // Sleep averages.
    final avgSleepHours = filteredSleep.isEmpty
        ? null
        : filteredSleep.map((s) => s.duration).reduce((a, b) => a + b) /
              filteredSleep.length;
    final avgSleepQuality = filteredSleep.isEmpty
        ? null
        : filteredSleep.map((s) => s.quality).reduce((a, b) => a + b) /
              filteredSleep.length;

    // Honest data-only natural language insights.
    final messages = <String>[];
    if (triggerStats.isNotEmpty) {
      final top = triggerStats.first;
      messages.add(
        'Your most recorded trigger in this period is ${top.trigger.label} (${top.count} ${top.count == 1 ? 'entry' : 'entries'}).',
      );
    }
    final loweredCount = filteredThoughts
        .where(
          (t) =>
              t.intensityAfter != null && t.intensityAfter! < t.intensityBefore,
        )
        .length;
    if (loweredCount > 0) {
      messages.add(
        'Your recorded emotional intensity was lower after reflection in $loweredCount ${loweredCount == 1 ? 'entry' : 'entries'}.',
      );
    }
    if (thisWeekAvg != null && lastWeekAvg != null) {
      final diff = thisWeekAvg - lastWeekAvg;
      if (diff.abs() >= 0.2) {
        final direction = diff > 0 ? 'higher' : 'lower';
        final currentDates =
            '${AppDateUtils.formatShortDate(thisWeekStart)} to ${AppDateUtils.formatShortDate(today)}';
        final lastWeekEnd = thisWeekStart.subtract(const Duration(days: 1));
        final priorDates =
            '${AppDateUtils.formatShortDate(lastWeekStart)} to ${AppDateUtils.formatShortDate(lastWeekEnd)}';
        messages.add(
          'Your average mood check-in score from $currentDates (${thisWeekAvg.toStringAsFixed(1)}/5) is $direction than from $priorDates (${lastWeekAvg.toStringAsFixed(1)}/5).',
        );
      }
    }
    if (avgSleepHours != null) {
      messages.add(
        'You logged an average of ${avgSleepHours.toStringAsFixed(1)} hours of sleep across ${filteredSleep.length} ${filteredSleep.length == 1 ? 'night' : 'nights'}.',
      );
    }

    return InsightsData(
      totalThoughts: filteredThoughts.length,
      reframedCount: filteredThoughts.where((t) => t.hasReflection).length,
      averageIntensityBefore: avgBefore,
      averageIntensityAfter: avgAfter,
      moodCheckinCount: filteredMoods.length,
      consistencyPercent: consistencyPercent,
      moodDistribution: moodDistribution,
      moodTrend: moodTrend,
      emotionFrequencies: emotionFrequencies,
      triggerFrequencies: triggerFrequencies,
      triggerStats: triggerStats,
      thisWeekAvgMood: thisWeekAvg,
      lastWeekAvgMood: lastWeekAvg,
      averageSleepHours: avgSleepHours,
      averageSleepQuality: avgSleepQuality,
      insightMessages: messages,
    );
  }
}

final insightsRangeProvider = StateProvider<InsightsRange>(
  (ref) => InsightsRange.month,
);

final customInsightsRangeProvider = StateProvider<DateTimeRange?>(
  (ref) => null,
);

final insightsDataProvider = Provider<InsightsData>((ref) {
  final moods = ref.watch(moodListProvider);
  final thoughts = ref.watch(thoughtListProvider);
  final journals = ref.watch(journalListProvider);
  final sleepEntries = ref.watch(sleepListProvider);
  final range = ref.watch(insightsRangeProvider);
  final customRange = ref.watch(customInsightsRangeProvider);

  return InsightsCalculator.compute(
    moods: moods,
    thoughts: thoughts,
    journals: journals,
    sleepEntries: sleepEntries,
    range: range,
    customRange: customRange,
  );
});
