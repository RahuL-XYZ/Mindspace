import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../day/data/life_day.dart';
import '../../day/providers/life_day_provider.dart';
import '../../habits/providers/sleep_provider.dart';
import '../../journal/providers/journal_provider.dart';
import '../../life_finance/providers/finance_provider.dart';
import '../../mood/providers/mood_provider.dart';
import '../../productivity/providers/productivity_provider.dart';
import '../../wellness/providers/wellness_provider.dart';
import '../data/life_analytics.dart';

final lifeAnalyticsProvider = Provider.autoDispose
    .family<AnalyticsReport, DateRangeWindow>((ref, window) {
      ref.watch(lifeDayRevisionProvider);
      ref.watch(wellnessRevisionProvider);
      ref.watch(productivityRevisionProvider);
      ref.watch(financeRevisionProvider);

      final dayRepo = ref.watch(lifeDayRepositoryProvider);
      final days = <String, LifeDay>{
        for (final key in window.dayKeys) key: dayRepo.read(key),
      };

      final wellnessRepo = ref.watch(wellnessRepositoryProvider);
      final productivityRepo = ref.watch(productivityRepositoryProvider);

      return AnalyticsReport.build(
        window: window,
        moods: ref.watch(moodListProvider),
        sleeps: ref.watch(sleepListProvider),
        journals: ref.watch(journalListProvider),
        days: days,
        meals: wellnessRepo.getAllMeals(),
        workouts: ref.watch(workoutsProvider),
        wellnessSessions: ref.watch(wellnessSessionsProvider),
        focusSessions: ref.watch(focusSessionsProvider),
        usageEntries: [
          for (final key in window.dayKeys)
            ...productivityRepo.getUsageForDay(key),
        ],
        learningEntries: ref.watch(learningEntriesProvider),
        transactions: ref.watch(transactionsProvider),
        relationships: ref.watch(relationshipActivitiesProvider),
        memories: ref.watch(memoriesProvider),
        achievements: ref.watch(achievementsProvider),
      );
    });
