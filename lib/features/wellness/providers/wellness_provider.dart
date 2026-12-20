import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/hive_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../day/providers/life_day_provider.dart';
import '../../habits/providers/sleep_provider.dart';
import '../data/wellness_models.dart';
import '../data/wellness_repository.dart';

final wellnessRepositoryProvider = Provider<WellnessRepository>(
  (ref) => WellnessRepository(HiveDatabase.wellnessBox),
);

final wellnessRevisionProvider = StateProvider<int>((ref) => 0);

Future<void> updateWellness(
  WidgetRef ref,
  Future<void> Function(WellnessRepository repo) action,
) async {
  await action(ref.read(wellnessRepositoryProvider));
  ref.read(wellnessRevisionProvider.notifier).state++;
}

final wellnessGoalsProvider = Provider<WellnessGoals>((ref) {
  ref.watch(wellnessRevisionProvider);
  return ref.watch(wellnessRepositoryProvider).getGoals();
});

final mealsForDayProvider = Provider.autoDispose.family<List<MealEntry>, String>((
  ref,
  dayKey,
) {
  ref.watch(wellnessRevisionProvider);
  return ref.watch(wellnessRepositoryProvider).getMealsForDay(dayKey);
});

final savedMealsProvider = Provider<List<SavedMeal>>((ref) {
  ref.watch(wellnessRevisionProvider);
  return ref.watch(wellnessRepositoryProvider).getSavedMeals();
});

final nutritionTotalsForDayProvider = Provider.autoDispose
    .family<NutritionTotals, String>((ref, dayKey) {
      final meals = ref.watch(mealsForDayProvider(dayKey));
      return NutritionTotals.fromMeals(meals);
    });

final workoutsProvider = Provider<List<WorkoutEntry>>((ref) {
  ref.watch(wellnessRevisionProvider);
  return ref.watch(wellnessRepositoryProvider).getAllWorkouts();
});

final personalRecordsProvider = Provider<List<PersonalRecord>>((ref) {
  return PersonalRecord.compute(ref.watch(workoutsProvider));
});

final bodyMeasurementsProvider = Provider<List<BodyMeasurement>>((ref) {
  ref.watch(wellnessRevisionProvider);
  return ref.watch(wellnessRepositoryProvider).getAllMeasurements();
});

final wellnessSessionsProvider = Provider<List<WellnessSession>>((ref) {
  ref.watch(wellnessRevisionProvider);
  return ref.watch(wellnessRepositoryProvider).getAllSessions();
});

final wellnessSessionsForDayProvider = Provider.autoDispose
    .family<List<WellnessSession>, String>((ref, dayKey) {
      final sessions = ref.watch(wellnessSessionsProvider);
      return sessions.where((s) => s.dayKey == dayKey).toList();
    });

final sleepMetadataProvider = Provider.autoDispose
    .family<SleepMetadata?, String>((ref, sleepEntryId) {
      ref.watch(wellnessRevisionProvider);
      return ref
          .watch(wellnessRepositoryProvider)
          .getSleepMetadata(sleepEntryId);
    });

/// 7-day hydration summary built from Phase 1 `LifeDay.water` entries.
final hydrationHistoryProvider = Provider.autoDispose
    .family<List<({String dayKey, DateTime date, int? totalMl})>, DateTime>((
      ref,
      endDate,
    ) {
      ref.watch(lifeDayRevisionProvider);
      final repo = ref.watch(lifeDayRepositoryProvider);
      final normalizedEnd = AppDateUtils.dateOnly(endDate);
      return List.generate(7, (index) {
        final date = AppDateUtils.addDays(normalizedEnd, index - 6);
        final key = AppDateUtils.dayKey(date);
        final day = repo.read(key);
        return (dayKey: key, date: date, totalMl: day.waterMl);
      });
    });

/// Sleep consistency & average summary across the last 7 or recorded days.
final sleepSummaryProvider = Provider<
  ({
    int count,
    double? averageHours,
    double? averageQuality,
    int nightsMeetingGoal,
  })
>((ref) {
  final entries = ref.watch(sleepListProvider);
  final goal = ref.watch(wellnessGoalsProvider).sleepTargetHours;
  final cutoff = AppDateUtils.addDays(DateTime.now(), -6);
  final recent = entries
      .where((e) => !AppDateUtils.dateOnly(e.date).isBefore(cutoff))
      .toList();
  if (recent.isEmpty) {
    return (
      count: 0,
      averageHours: null,
      averageQuality: null,
      nightsMeetingGoal: 0,
    );
  }
  final totalHours = recent.fold<double>(0, (sum, e) => sum + e.duration);
  final totalQuality = recent.fold<int>(0, (sum, e) => sum + e.quality);
  final meetingGoal = recent.where((e) => e.duration >= goal).length;
  return (
    count: recent.length,
    averageHours: totalHours / recent.length,
    averageQuality: totalQuality / recent.length,
    nightsMeetingGoal: meetingGoal,
  );
});
