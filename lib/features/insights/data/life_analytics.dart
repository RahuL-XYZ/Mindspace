import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';
import '../../day/data/life_category.dart';
import '../../day/data/life_day.dart';
import '../../habits/data/models/sleep_entry.dart';
import '../../journal/data/models/journal_entry.dart';
import '../../life_finance/data/finance_models.dart';
import '../../mood/data/models/mood_entry.dart';
import '../../productivity/data/productivity_models.dart';
import '../../wellness/data/wellness_models.dart';

enum ReportPeriod {
  daily('Daily'),
  weekly('Weekly'),
  monthly('Monthly'),
  quarterly('Quarterly'),
  yearly('Yearly'),
  custom('Custom');

  const ReportPeriod(this.label);
  final String label;
}

@immutable
class DateRangeWindow {
  const DateRangeWindow({
    required this.start,
    required this.end,
    required this.period,
  });

  final DateTime start;
  final DateTime end;
  final ReportPeriod period;

  factory DateRangeWindow.forPeriod(
    ReportPeriod period, {
    DateTime? anchor,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final end = AppDateUtils.dateOnly(customEnd ?? anchor ?? DateTime.now());
    final start = switch (period) {
      ReportPeriod.daily => end,
      ReportPeriod.weekly => AppDateUtils.addDays(end, -6),
      ReportPeriod.monthly => AppDateUtils.addDays(end, -29),
      ReportPeriod.quarterly => AppDateUtils.addDays(end, -89),
      ReportPeriod.yearly => AppDateUtils.addDays(end, -364),
      ReportPeriod.custom => AppDateUtils.dateOnly(
        customStart ?? AppDateUtils.addDays(end, -6),
      ),
    };
    return DateRangeWindow(
      start: start.isAfter(end) ? end : start,
      end: end,
      period: period,
    );
  }

  int get dayCount => end.difference(start).inDays + 1;

  Iterable<String> get dayKeys sync* {
    for (var i = 0; i < dayCount; i++) {
      yield AppDateUtils.dayKey(AppDateUtils.addDays(start, i));
    }
  }

  bool containsDayKey(String dayKey) {
    final date = AppDateUtils.parseDay(dayKey);
    if (date == null) return false;
    return !date.isBefore(start) && !date.isAfter(end);
  }
}

@immutable
class LifeBalanceScore {
  const LifeBalanceScore({
    required this.category,
    required this.activityCount,
    required this.normalizedScore,
  });

  final LifeCategory category;
  final int activityCount;
  final double normalizedScore;

  bool get hasData => activityCount > 0;
}

@immutable
class AnalyticsReport {
  const AnalyticsReport({
    required this.window,
    required this.daysWithAnyLog,
    required this.moodSampleCount,
    required this.averageMoodScore,
    required this.sleepSampleCount,
    required this.averageSleepHours,
    required this.hydrationDaysLogged,
    required this.averageHydrationMl,
    required this.nutritionDaysLogged,
    required this.verifiedCalories,
    required this.estimatedCalories,
    required this.workoutCount,
    required this.totalWorkoutMinutes,
    required this.focusSessionCount,
    required this.totalFocusMinutes,
    required this.digitalUsageMinutes,
    required this.financeByCurrency,
    required this.lifeBalance,
    required this.recommendations,
  });

  final DateRangeWindow window;
  final int daysWithAnyLog;
  final int moodSampleCount;
  final double? averageMoodScore;
  final int sleepSampleCount;
  final double? averageSleepHours;
  final int hydrationDaysLogged;
  final double? averageHydrationMl;
  final int nutritionDaysLogged;
  final int verifiedCalories;
  final int estimatedCalories;
  final int workoutCount;
  final int totalWorkoutMinutes;
  final int focusSessionCount;
  final int totalFocusMinutes;
  final int digitalUsageMinutes;
  final Map<String, CurrencySummary> financeByCurrency;
  final List<LifeBalanceScore> lifeBalance;
  final List<String> recommendations;

  double get consistencyRatio =>
      window.dayCount <= 0 ? 0 : (daysWithAnyLog / window.dayCount).clamp(0.0, 1.0);

  String get accessibleSummary {
    final parts = <String>[
      '${window.period.label} report covering ${window.dayCount} days, '
          'with activity recorded on $daysWithAnyLog days.',
      moodSampleCount == 0
          ? 'No mood check-ins recorded.'
          : 'Average mood ${averageMoodScore!.toStringAsFixed(1)} out of 5 from $moodSampleCount entries.',
      sleepSampleCount == 0
          ? 'No sleep logged.'
          : 'Average sleep ${averageSleepHours!.toStringAsFixed(1)} hours across $sleepSampleCount nights.',
    ];
    final activeCategories = lifeBalance.where((b) => b.hasData).toList();
    if (activeCategories.isNotEmpty) {
      final top = activeCategories.reduce(
        (a, b) => a.activityCount >= b.activityCount ? a : b,
      );
      parts.add(
        'Most active category: ${top.category.label} with ${top.activityCount} records.',
      );
    }
    return parts.join(' ');
  }

  static AnalyticsReport build({
    required DateRangeWindow window,
    required List<MoodEntry> moods,
    required List<SleepEntry> sleeps,
    required List<JournalEntry> journals,
    required Map<String, LifeDay> days,
    required List<MealEntry> meals,
    required List<WorkoutEntry> workouts,
    required List<WellnessSession> wellnessSessions,
    required List<FocusSessionRecord> focusSessions,
    required List<DigitalUsageEntry> usageEntries,
    required List<LearningEntry> learningEntries,
    required List<FinanceTransaction> transactions,
    required List<RelationshipActivity> relationships,
    required List<MemoryItem> memories,
    required List<PersonalAchievement> achievements,
  }) {
    final activeDays = <String>{};
    final counts = <LifeCategory, int>{
      for (final c in LifeCategory.values) c: 0,
    };
    void bump(LifeCategory c, String dayKey) {
      counts[c] = (counts[c] ?? 0) + 1;
      activeDays.add(dayKey);
    }

    final inRangeMoods = <MoodEntry>[];
    for (final m in moods) {
      final k = AppDateUtils.dayKey(m.createdAt);
      if (window.containsDayKey(k)) {
        inRangeMoods.add(m);
        bump(LifeCategory.mental, k);
      }
    }

    final inRangeSleeps = <SleepEntry>[];
    for (final s in sleeps) {
      final k = AppDateUtils.dayKey(s.date);
      if (window.containsDayKey(k)) {
        inRangeSleeps.add(s);
        bump(LifeCategory.physical, k);
      }
    }

    for (final j in journals) {
      final k = AppDateUtils.dayKey(j.createdAt);
      if (window.containsDayKey(k)) {
        bump(LifeCategory.mental, k);
      }
    }

    var hydrationDays = 0;
    var hydrationTotal = 0;
    for (final k in window.dayKeys) {
      final day = days[k];
      if (day == null) continue;
      if (day.waterMl != null && day.waterMl! > 0) {
        hydrationDays++;
        hydrationTotal += day.waterMl!;
        bump(LifeCategory.physical, k);
      }
      if (day.metrics.isNotEmpty || day.priorities.isNotEmpty) {
        activeDays.add(k);
      }
    }

    final mealDays = <String>{};
    var verifiedCal = 0;
    var estimatedCal = 0;
    for (final meal in meals) {
      if (!window.containsDayKey(meal.dayKey)) continue;
      mealDays.add(meal.dayKey);
      bump(LifeCategory.physical, meal.dayKey);
      if (meal.provenance == DataProvenance.verified) {
        verifiedCal += meal.calories;
      } else {
        estimatedCal += meal.calories;
      }
    }

    var workoutCount = 0;
    var workoutMin = 0;
    for (final w in workouts) {
      if (!window.containsDayKey(w.dayKey)) continue;
      workoutCount++;
      workoutMin += w.durationMin;
      bump(LifeCategory.physical, w.dayKey);
    }

    for (final s in wellnessSessions) {
      if (window.containsDayKey(s.dayKey)) {
        bump(LifeCategory.mental, s.dayKey);
      }
    }

    var focusCount = 0;
    var focusSec = 0;
    for (final f in focusSessions) {
      if (!window.containsDayKey(f.dayKey)) continue;
      focusCount++;
      focusSec += f.durationSeconds;
      bump(
        f.kind == TimerKind.detox
            ? LifeCategory.digital
            : LifeCategory.productivity,
        f.dayKey,
      );
    }

    var usageMin = 0;
    for (final u in usageEntries) {
      if (!window.containsDayKey(u.dayKey)) continue;
      usageMin += u.minutes;
      bump(LifeCategory.digital, u.dayKey);
    }

    for (final l in learningEntries) {
      if (window.containsDayKey(l.dayKey)) {
        bump(LifeCategory.development, l.dayKey);
      }
    }

    final inRangeTxs = <FinanceTransaction>[];
    for (final tx in transactions) {
      if (window.containsDayKey(tx.dayKey)) {
        inRangeTxs.add(tx);
        bump(LifeCategory.finance, tx.dayKey);
      }
    }

    for (final r in relationships) {
      if (window.containsDayKey(r.dayKey)) {
        bump(LifeCategory.relationships, r.dayKey);
      }
    }
    for (final mem in memories) {
      if (window.containsDayKey(mem.dayKey)) {
        bump(LifeCategory.relationships, mem.dayKey);
      }
    }
    for (final ach in achievements) {
      if (window.containsDayKey(ach.dayKey)) {
        bump(LifeCategory.development, ach.dayKey);
      }
    }

    final maxCount = counts.values.fold<int>(0, (m, v) => v > m ? v : m);
    final lifeBalance = LifeCategory.values
        .map(
          (c) => LifeBalanceScore(
            category: c,
            activityCount: counts[c] ?? 0,
            normalizedScore: maxCount == 0 ? 0 : (counts[c] ?? 0) / maxCount,
          ),
        )
        .toList();

    final avgMood = inRangeMoods.isEmpty
        ? null
        : inRangeMoods.fold<int>(0, (sum, m) => sum + m.mood.score) /
              inRangeMoods.length;
    final avgSleep = inRangeSleeps.isEmpty
        ? null
        : inRangeSleeps.fold<double>(0, (sum, s) => sum + s.duration) /
              inRangeSleeps.length;
    final avgHydration =
        hydrationDays == 0 ? null : hydrationTotal / hydrationDays;

    // Sample-size gated, honest, optional recommendations.
    final recommendations = <String>[];
    if (inRangeSleeps.length >= 3 && avgSleep! < 7.0) {
      recommendations.add(
        'Your average sleep is ${avgSleep.toStringAsFixed(1)}h across '
        '${inRangeSleeps.length} nights. Consider an earlier wind-down routine.',
      );
    }
    if (hydrationDays >= 3 && avgHydration! < 1800) {
      recommendations.add(
        'Average logged water is ${avgHydration.round()} mL/day across '
        '$hydrationDays days. Try setting a morning hydration cue.',
      );
    }
    if (inRangeMoods.length >= 3 && avgMood! <= 2.5) {
      recommendations.add(
        'Mood averaged ${avgMood.toStringAsFixed(1)}/5 across '
        '${inRangeMoods.length} check-ins. Short breathing or grounding breaks may help.',
      );
    }
    if (recommendations.isEmpty) {
      recommendations.add(
        activeDays.length < 3
            ? 'Record at least 3 days of data for personalized patterns.'
            : 'No warning signals found in your recorded data for this range.',
      );
    }

    return AnalyticsReport(
      window: window,
      daysWithAnyLog: activeDays.length,
      moodSampleCount: inRangeMoods.length,
      averageMoodScore: avgMood,
      sleepSampleCount: inRangeSleeps.length,
      averageSleepHours: avgSleep,
      hydrationDaysLogged: hydrationDays,
      averageHydrationMl: avgHydration,
      nutritionDaysLogged: mealDays.length,
      verifiedCalories: verifiedCal,
      estimatedCalories: estimatedCal,
      workoutCount: workoutCount,
      totalWorkoutMinutes: workoutMin,
      focusSessionCount: focusCount,
      totalFocusMinutes: (focusSec / 60).round(),
      digitalUsageMinutes: usageMin,
      financeByCurrency: CurrencySummary.groupByCurrency(inRangeTxs),
      lifeBalance: lifeBalance,
      recommendations: recommendations,
    );
  }
}
