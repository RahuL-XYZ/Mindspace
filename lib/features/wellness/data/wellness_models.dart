import 'package:flutter/foundation.dart';

/// Indicates whether a nutrition reading is user-estimated or label/verified.
enum DataProvenance {
  estimated('Estimated'),
  verified('Verified');

  const DataProvenance(this.label);
  final String label;
}

enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snack');

  const MealType(this.label);
  final String label;
}

enum WellnessSessionType {
  breathing('Breathing'),
  grounding('Grounding'),
  pause('Mindful pause'),
  reframe('Thought reframe'),
  meditation('Meditation'),
  soundscape('Soundscape');

  const WellnessSessionType(this.label);
  final String label;
}

@immutable
class NutritionTotals {
  const NutritionTotals({
    this.verifiedCalories = 0,
    this.verifiedProteinG = 0,
    this.verifiedCarbsG = 0,
    this.verifiedFatG = 0,
    this.estimatedCalories = 0,
    this.estimatedProteinG = 0,
    this.estimatedCarbsG = 0,
    this.estimatedFatG = 0,
    this.verifiedCount = 0,
    this.estimatedCount = 0,
  });

  final int verifiedCalories;
  final double verifiedProteinG;
  final double verifiedCarbsG;
  final double verifiedFatG;
  final int estimatedCalories;
  final double estimatedProteinG;
  final double estimatedCarbsG;
  final double estimatedFatG;
  final int verifiedCount;
  final int estimatedCount;

  int get totalCalories => verifiedCalories + estimatedCalories;
  double get totalProteinG => verifiedProteinG + estimatedProteinG;
  double get totalCarbsG => verifiedCarbsG + estimatedCarbsG;
  double get totalFatG => verifiedFatG + estimatedFatG;
  int get totalCount => verifiedCount + estimatedCount;

  static NutritionTotals fromMeals(Iterable<MealEntry> meals) {
    var vCal = 0, eCal = 0, vCount = 0, eCount = 0;
    var vPro = 0.0, vCarb = 0.0, vFat = 0.0;
    var ePro = 0.0, eCarb = 0.0, eFat = 0.0;
    for (final meal in meals) {
      if (meal.provenance == DataProvenance.verified) {
        vCount++;
        vCal += meal.calories;
        vPro += meal.proteinG ?? 0;
        vCarb += meal.carbsG ?? 0;
        vFat += meal.fatG ?? 0;
      } else {
        eCount++;
        eCal += meal.calories;
        ePro += meal.proteinG ?? 0;
        eCarb += meal.carbsG ?? 0;
        eFat += meal.fatG ?? 0;
      }
    }
    return NutritionTotals(
      verifiedCalories: vCal,
      verifiedProteinG: vPro,
      verifiedCarbsG: vCarb,
      verifiedFatG: vFat,
      estimatedCalories: eCal,
      estimatedProteinG: ePro,
      estimatedCarbsG: eCarb,
      estimatedFatG: eFat,
      verifiedCount: vCount,
      estimatedCount: eCount,
    );
  }
}

@immutable
class MealEntry {
  const MealEntry({
    required this.id,
    required this.dayKey,
    required this.type,
    required this.name,
    required this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    required this.provenance,
    required this.recordedAt,
    this.note,
  });

  final String id;
  final String dayKey;
  final MealType type;
  final String name;
  final int calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final DataProvenance provenance;
  final DateTime recordedAt;
  final String? note;

  factory MealEntry.fromMap(Map map) {
    if (map['version'] != 1) throw const FormatException('Unknown meal version');
    return MealEntry(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      type: MealType.values.byName(map['type'] as String),
      name: map['name'] as String,
      calories: map['calories'] as int,
      proteinG: (map['proteinG'] as num?)?.toDouble(),
      carbsG: (map['carbsG'] as num?)?.toDouble(),
      fatG: (map['fatG'] as num?)?.toDouble(),
      provenance: DataProvenance.values.byName(map['provenance'] as String),
      recordedAt: map['recordedAt'] as DateTime,
      note: map['note'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'type': type.name,
    'name': name,
    'calories': calories,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'provenance': provenance.name,
    'recordedAt': recordedAt,
    'note': note,
  };
}

@immutable
class SavedMeal {
  const SavedMeal({
    required this.id,
    required this.name,
    required this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    required this.provenance,
  });

  final String id;
  final String name;
  final int calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final DataProvenance provenance;

  factory SavedMeal.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown saved meal version');
    }
    return SavedMeal(
      id: map['id'] as String,
      name: map['name'] as String,
      calories: map['calories'] as int,
      proteinG: (map['proteinG'] as num?)?.toDouble(),
      carbsG: (map['carbsG'] as num?)?.toDouble(),
      fatG: (map['fatG'] as num?)?.toDouble(),
      provenance: DataProvenance.values.byName(map['provenance'] as String),
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'name': name,
    'calories': calories,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'provenance': provenance.name,
  };
}

@immutable
class WorkoutSet {
  const WorkoutSet({this.reps, this.weightKg, this.durationSec});

  final int? reps;
  final double? weightKg;
  final int? durationSec;

  factory WorkoutSet.fromMap(Map map) => WorkoutSet(
    reps: map['reps'] as int?,
    weightKg: (map['weightKg'] as num?)?.toDouble(),
    durationSec: map['durationSec'] as int?,
  );

  Map<String, Object?> toMap() => {
    'reps': reps,
    'weightKg': weightKg,
    'durationSec': durationSec,
  };
}

@immutable
class WorkoutExercise {
  const WorkoutExercise({required this.name, required this.sets});

  final String name;
  final List<WorkoutSet> sets;

  factory WorkoutExercise.fromMap(Map map) => WorkoutExercise(
    name: map['name'] as String,
    sets: List.unmodifiable(
      (map['sets'] as List).map((item) => WorkoutSet.fromMap(item as Map)),
    ),
  );

  Map<String, Object?> toMap() => {
    'name': name,
    'sets': sets.map((s) => s.toMap()).toList(),
  };
}

@immutable
class WorkoutEntry {
  const WorkoutEntry({
    required this.id,
    required this.dayKey,
    required this.title,
    required this.durationMin,
    this.exercises = const [],
    required this.recordedAt,
    this.note,
  });

  final String id;
  final String dayKey;
  final String title;
  final int durationMin;
  final List<WorkoutExercise> exercises;
  final DateTime recordedAt;
  final String? note;

  factory WorkoutEntry.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown workout version');
    }
    return WorkoutEntry(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      title: map['title'] as String,
      durationMin: map['durationMin'] as int,
      exercises: List.unmodifiable(
        (map['exercises'] as List).map(
          (item) => WorkoutExercise.fromMap(item as Map),
        ),
      ),
      recordedAt: map['recordedAt'] as DateTime,
      note: map['note'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'title': title,
    'durationMin': durationMin,
    'exercises': exercises.map((e) => e.toMap()).toList(),
    'recordedAt': recordedAt,
    'note': note,
  };
}

@immutable
class PersonalRecord {
  const PersonalRecord({
    required this.exerciseName,
    required this.bestWeightKg,
    required this.bestReps,
    required this.dayKey,
  });

  final String exerciseName;
  final double? bestWeightKg;
  final int? bestReps;
  final String dayKey;

  static List<PersonalRecord> compute(Iterable<WorkoutEntry> workouts) {
    final bestByName = <String, PersonalRecord>{};
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        final key = exercise.name.trim().toLowerCase();
        if (key.isEmpty) continue;
        for (final set in exercise.sets) {
          if (set.weightKg == null && set.reps == null) continue;
          final current = bestByName[key];
          final betterWeight =
              (set.weightKg ?? -1) > (current?.bestWeightKg ?? -1);
          final sameWeightMoreReps =
              set.weightKg == current?.bestWeightKg &&
              (set.reps ?? -1) > (current?.bestReps ?? -1);
          if (current == null || betterWeight || sameWeightMoreReps) {
            bestByName[key] = PersonalRecord(
              exerciseName: exercise.name.trim(),
              bestWeightKg: set.weightKg,
              bestReps: set.reps,
              dayKey: workout.dayKey,
            );
          }
        }
      }
    }
    return bestByName.values.toList()
      ..sort((a, b) => a.exerciseName.compareTo(b.exerciseName));
  }
}

@immutable
class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.dayKey,
    this.weightKg,
    this.bodyFatPct,
    this.waistCm,
    this.chestCm,
    this.hipsCm,
    this.note,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final double? weightKg;
  final double? bodyFatPct;
  final double? waistCm;
  final double? chestCm;
  final double? hipsCm;
  final String? note;
  final DateTime recordedAt;

  bool get hasAnyMetric =>
      weightKg != null ||
      bodyFatPct != null ||
      waistCm != null ||
      chestCm != null ||
      hipsCm != null;

  factory BodyMeasurement.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown body measurement version');
    }
    return BodyMeasurement(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      bodyFatPct: (map['bodyFatPct'] as num?)?.toDouble(),
      waistCm: (map['waistCm'] as num?)?.toDouble(),
      chestCm: (map['chestCm'] as num?)?.toDouble(),
      hipsCm: (map['hipsCm'] as num?)?.toDouble(),
      note: map['note'] as String?,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'weightKg': weightKg,
    'bodyFatPct': bodyFatPct,
    'waistCm': waistCm,
    'chestCm': chestCm,
    'hipsCm': hipsCm,
    'note': note,
    'recordedAt': recordedAt,
  };
}

@immutable
class WellnessSession {
  const WellnessSession({
    required this.id,
    required this.dayKey,
    required this.type,
    required this.title,
    required this.durationSeconds,
    required this.recordedAt,
    this.completed = true,
    this.note,
  });

  final String id;
  final String dayKey;
  final WellnessSessionType type;
  final String title;
  final int durationSeconds;
  final DateTime recordedAt;
  final bool completed;
  final String? note;

  factory WellnessSession.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown wellness session version');
    }
    return WellnessSession(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      type: WellnessSessionType.values.byName(map['type'] as String),
      title: map['title'] as String,
      durationSeconds: map['durationSeconds'] as int,
      recordedAt: map['recordedAt'] as DateTime,
      completed: map['completed'] as bool? ?? true,
      note: map['note'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'type': type.name,
    'title': title,
    'durationSeconds': durationSeconds,
    'recordedAt': recordedAt,
    'completed': completed,
    'note': note,
  };
}

@immutable
class SleepMetadata {
  const SleepMetadata({
    required this.sleepEntryId,
    this.interruptions = 0,
    this.notes,
  });

  final String sleepEntryId;
  final int interruptions;
  final String? notes;

  factory SleepMetadata.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown sleep metadata version');
    }
    return SleepMetadata(
      sleepEntryId: map['sleepEntryId'] as String,
      interruptions: map['interruptions'] as int? ?? 0,
      notes: map['notes'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'sleepEntryId': sleepEntryId,
    'interruptions': interruptions,
    'notes': notes,
  };
}

@immutable
class WellnessGoals {
  const WellnessGoals({
    this.sleepTargetHours = 8.0,
    this.hydrationTargetMl = 2500,
    this.meditationTargetMinutes = 10,
    this.dailyCaloriesTarget,
  });

  final double sleepTargetHours;
  final int hydrationTargetMl;
  final int meditationTargetMinutes;
  final int? dailyCaloriesTarget;

  WellnessGoals copyWith({
    double? sleepTargetHours,
    int? hydrationTargetMl,
    int? meditationTargetMinutes,
    int? Function()? dailyCaloriesTarget,
  }) {
    return WellnessGoals(
      sleepTargetHours: sleepTargetHours ?? this.sleepTargetHours,
      hydrationTargetMl: hydrationTargetMl ?? this.hydrationTargetMl,
      meditationTargetMinutes:
          meditationTargetMinutes ?? this.meditationTargetMinutes,
      dailyCaloriesTarget: dailyCaloriesTarget != null
          ? dailyCaloriesTarget()
          : this.dailyCaloriesTarget,
    );
  }

  factory WellnessGoals.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown wellness goals version');
    }
    return WellnessGoals(
      sleepTargetHours: (map['sleepTargetHours'] as num?)?.toDouble() ?? 8.0,
      hydrationTargetMl: map['hydrationTargetMl'] as int? ?? 2500,
      meditationTargetMinutes: map['meditationTargetMinutes'] as int? ?? 10,
      dailyCaloriesTarget: map['dailyCaloriesTarget'] as int?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'sleepTargetHours': sleepTargetHours,
    'hydrationTargetMl': hydrationTargetMl,
    'meditationTargetMinutes': meditationTargetMinutes,
    'dailyCaloriesTarget': dailyCaloriesTarget,
  };
}
