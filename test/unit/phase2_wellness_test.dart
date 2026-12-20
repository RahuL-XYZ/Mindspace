import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/wellness/data/wellness_models.dart';
import 'package:mindspace/features/wellness/data/wellness_repository.dart';

void main() {
  late Directory tempDir;
  late Box<Map> box;
  late WellnessRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_wellness_');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map>(HiveDatabase.wellnessBoxName);
    repo = WellnessRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('nutrition totals separate verified and estimated entries', () async {
    final now = DateTime(2026, 12, 20, 12);
    await repo.saveMeal(
      MealEntry(
        id: 'm1',
        dayKey: '2026-12-20',
        type: MealType.breakfast,
        name: 'Greek yogurt',
        calories: 200,
        proteinG: 20,
        carbsG: 12,
        fatG: 5,
        provenance: DataProvenance.verified,
        recordedAt: now,
      ),
    );
    await repo.saveMeal(
      MealEntry(
        id: 'm2',
        dayKey: '2026-12-20',
        type: MealType.lunch,
        name: 'Cafe wrap',
        calories: 550,
        proteinG: 25,
        carbsG: 50,
        fatG: 22,
        provenance: DataProvenance.estimated,
        recordedAt: now.add(const Duration(hours: 3)),
      ),
    );

    final meals = repo.getMealsForDay('2026-12-20');
    final totals = NutritionTotals.fromMeals(meals);

    expect(totals.verifiedCount, 1);
    expect(totals.verifiedCalories, 200);
    expect(totals.verifiedProteinG, 20);
    expect(totals.estimatedCount, 1);
    expect(totals.estimatedCalories, 550);
    expect(totals.estimatedProteinG, 25);
    expect(totals.totalCalories, 750);
  });

  test('saved meals persist and reload cleanly', () async {
    await repo.saveMealTemplate(
      const SavedMeal(
        id: 's1',
        name: 'Oats & banana',
        calories: 380,
        proteinG: 14,
        provenance: DataProvenance.verified,
      ),
    );

    final saved = repo.getSavedMeals();
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Oats & banana');
    expect(saved.single.provenance, DataProvenance.verified);
  });

  test('personal records pick highest weight and tie-break by reps', () async {
    final now = DateTime(2026, 12, 20, 18);
    await repo.saveWorkout(
      WorkoutEntry(
        id: 'w1',
        dayKey: '2026-12-18',
        title: 'Push A',
        durationMin: 45,
        recordedAt: now.subtract(const Duration(days: 2)),
        exercises: const [
          WorkoutExercise(
            name: 'Bench Press',
            sets: [
              WorkoutSet(reps: 8, weightKg: 60),
              WorkoutSet(reps: 10, weightKg: 60),
            ],
          ),
        ],
      ),
    );
    await repo.saveWorkout(
      WorkoutEntry(
        id: 'w2',
        dayKey: '2026-12-20',
        title: 'Push B',
        durationMin: 50,
        recordedAt: now,
        exercises: const [
          WorkoutExercise(
            name: 'bench press',
            sets: [WorkoutSet(reps: 5, weightKg: 70)],
          ),
        ],
      ),
    );

    final prs = PersonalRecord.compute(repo.getAllWorkouts());
    expect(prs, hasLength(1));
    expect(prs.single.bestWeightKg, 70);
    expect(prs.single.bestReps, 5);
    expect(prs.single.dayKey, '2026-12-20');
  });

  test('body measurements reject empty records and preserve nulls', () async {
    await expectLater(
      repo.saveMeasurement(
        BodyMeasurement(
          id: 'b0',
          dayKey: '2026-12-20',
          recordedAt: DateTime(2026, 12, 20),
        ),
      ),
      throwsArgumentError,
    );

    await repo.saveMeasurement(
      BodyMeasurement(
        id: 'b1',
        dayKey: '2026-12-20',
        weightKg: 72.4,
        recordedAt: DateTime(2026, 12, 20),
      ),
    );
    final loaded = repo.getAllMeasurements().single;
    expect(loaded.weightKg, 72.4);
    expect(loaded.bodyFatPct, isNull);
    expect(loaded.waistCm, isNull);
  });

  test('goals, sleep metadata, and sessions persist across reopen', () async {
    await repo.saveGoals(
      const WellnessGoals(
        sleepTargetHours: 7.5,
        hydrationTargetMl: 3000,
        meditationTargetMinutes: 15,
        dailyCaloriesTarget: 2200,
      ),
    );
    await repo.saveSleepMetadata(
      const SleepMetadata(sleepEntryId: 'sleep-1', interruptions: 2),
    );
    await repo.saveSession(
      WellnessSession(
        id: 'sess-1',
        dayKey: '2026-12-20',
        type: WellnessSessionType.meditation,
        title: 'Morning stillness',
        durationSeconds: 600,
        recordedAt: DateTime(2026, 12, 20, 7, 30),
      ),
    );

    await box.close();
    box = await Hive.openBox<Map>(HiveDatabase.wellnessBoxName);
    repo = WellnessRepository(box);

    final goals = repo.getGoals();
    expect(goals.sleepTargetHours, 7.5);
    expect(goals.hydrationTargetMl, 3000);
    expect(goals.meditationTargetMinutes, 15);
    expect(goals.dailyCaloriesTarget, 2200);
    expect(repo.getSleepMetadata('sleep-1')?.interruptions, 2);
    expect(repo.getSessionsForDay('2026-12-20').single.durationSeconds, 600);
  });
}
