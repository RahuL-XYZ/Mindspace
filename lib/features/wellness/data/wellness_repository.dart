import 'package:hive/hive.dart';

import 'wellness_models.dart';

/// Local-only Hive repository for Phase 2 mental and physical wellness records.
///
/// All records live in `life_wellness_v1` with stable namespace prefixes so they
/// never leak into legacy Firestore sync boxes and are cleared automatically by
/// [HiveDatabase.clearAllData].
class WellnessRepository {
  WellnessRepository(this._box);

  final Box<Map> _box;
  bool _clearing = false;

  static const _mealPrefix = 'meal:';
  static const _savedMealPrefix = 'saved_meal:';
  static const _workoutPrefix = 'workout:';
  static const _measurementPrefix = 'measurement:';
  static const _sessionPrefix = 'session:';
  static const _sleepMetaPrefix = 'sleep_meta:';
  static const _goalsKey = 'goals';

  void _ensureWritable() {
    if (_clearing) throw StateError('Data erase is in progress');
  }

  // ---- Goals ----
  WellnessGoals getGoals() {
    final raw = _box.get(_goalsKey);
    return raw == null ? const WellnessGoals() : WellnessGoals.fromMap(raw);
  }

  Future<void> saveGoals(WellnessGoals goals) async {
    _ensureWritable();
    if (goals.sleepTargetHours < 1 || goals.sleepTargetHours > 16) {
      throw ArgumentError('Sleep target must be between 1 and 16 hours');
    }
    if (goals.hydrationTargetMl < 250 || goals.hydrationTargetMl > 10000) {
      throw ArgumentError(
        'Hydration target must be between 250 and 10000 mL',
      );
    }
    if (goals.meditationTargetMinutes < 1 ||
        goals.meditationTargetMinutes > 240) {
      throw ArgumentError(
        'Meditation target must be between 1 and 240 minutes',
      );
    }
    final cal = goals.dailyCaloriesTarget;
    if (cal != null && (cal < 500 || cal > 10000)) {
      throw ArgumentError('Calorie target must be between 500 and 10000 kcal');
    }
    await _box.put(_goalsKey, goals.toMap());
  }

  // ---- Sleep Metadata ----
  SleepMetadata? getSleepMetadata(String sleepEntryId) {
    final raw = _box.get('$_sleepMetaPrefix$sleepEntryId');
    return raw == null ? null : SleepMetadata.fromMap(raw);
  }

  Future<void> saveSleepMetadata(SleepMetadata meta) async {
    _ensureWritable();
    if (meta.interruptions < 0 || meta.interruptions > 50) {
      throw ArgumentError('Interruptions must be between 0 and 50');
    }
    await _box.put('$_sleepMetaPrefix${meta.sleepEntryId}', meta.toMap());
  }

  Future<void> deleteSleepMetadata(String sleepEntryId) async {
    _ensureWritable();
    await _box.delete('$_sleepMetaPrefix$sleepEntryId');
  }

  // ---- Meals & Saved Meals ----
  List<MealEntry> getMealsForDay(String dayKey) {
    return _readByPrefix(_mealPrefix, MealEntry.fromMap)
        .where((meal) => meal.dayKey == dayKey)
        .toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
  }

  List<MealEntry> getAllMeals() {
    return _readByPrefix(_mealPrefix, MealEntry.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveMeal(MealEntry meal) async {
    _ensureWritable();
    if (meal.name.trim().isEmpty || meal.name.length > 100) {
      throw ArgumentError('Meal name must be 1-100 characters');
    }
    if (meal.calories < 0 || meal.calories > 10000) {
      throw ArgumentError('Calories must be between 0 and 10000');
    }
    await _box.put('$_mealPrefix${meal.id}', meal.toMap());
  }

  Future<void> deleteMeal(String id) async {
    _ensureWritable();
    await _box.delete('$_mealPrefix$id');
  }

  List<SavedMeal> getSavedMeals() {
    return _readByPrefix(_savedMealPrefix, SavedMeal.fromMap)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<void> saveMealTemplate(SavedMeal template) async {
    _ensureWritable();
    if (template.name.trim().isEmpty || template.name.length > 100) {
      throw ArgumentError('Template name must be 1-100 characters');
    }
    if (template.calories < 0 || template.calories > 10000) {
      throw ArgumentError('Calories must be between 0 and 10000');
    }
    await _box.put('$_savedMealPrefix${template.id}', template.toMap());
  }

  Future<void> deleteSavedMeal(String id) async {
    _ensureWritable();
    await _box.delete('$_savedMealPrefix$id');
  }

  // ---- Workouts ----
  List<WorkoutEntry> getAllWorkouts() {
    return _readByPrefix(_workoutPrefix, WorkoutEntry.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  List<WorkoutEntry> getWorkoutsForDay(String dayKey) {
    return getAllWorkouts().where((w) => w.dayKey == dayKey).toList();
  }

  Future<void> saveWorkout(WorkoutEntry workout) async {
    _ensureWritable();
    if (workout.title.trim().isEmpty || workout.title.length > 100) {
      throw ArgumentError('Workout title must be 1-100 characters');
    }
    if (workout.durationMin < 1 || workout.durationMin > 720) {
      throw ArgumentError('Workout duration must be 1-720 minutes');
    }
    await _box.put('$_workoutPrefix${workout.id}', workout.toMap());
  }

  Future<void> deleteWorkout(String id) async {
    _ensureWritable();
    await _box.delete('$_workoutPrefix$id');
  }

  // ---- Body Measurements ----
  List<BodyMeasurement> getAllMeasurements() {
    return _readByPrefix(_measurementPrefix, BodyMeasurement.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveMeasurement(BodyMeasurement measurement) async {
    _ensureWritable();
    if (!measurement.hasAnyMetric) {
      throw ArgumentError('At least one body measurement is required');
    }
    await _box.put(
      '$_measurementPrefix${measurement.id}',
      measurement.toMap(),
    );
  }

  Future<void> deleteMeasurement(String id) async {
    _ensureWritable();
    await _box.delete('$_measurementPrefix$id');
  }

  // ---- Wellness Sessions (Meditation & Soundscapes) ----
  List<WellnessSession> getAllSessions() {
    return _readByPrefix(_sessionPrefix, WellnessSession.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  List<WellnessSession> getSessionsForDay(String dayKey) {
    return getAllSessions().where((s) => s.dayKey == dayKey).toList();
  }

  Future<void> saveSession(WellnessSession session) async {
    _ensureWritable();
    if (session.title.trim().isEmpty || session.title.length > 120) {
      throw ArgumentError('Session title must be 1-120 characters');
    }
    if (session.durationSeconds < 1 || session.durationSeconds > 86400) {
      throw ArgumentError('Session duration must be 1-86400 seconds');
    }
    await _box.put('$_sessionPrefix${session.id}', session.toMap());
  }

  Future<void> deleteSession(String id) async {
    _ensureWritable();
    await _box.delete('$_sessionPrefix$id');
  }

  Future<void> duringErase(Future<void> Function() erase) async {
    _clearing = true;
    try {
      await erase();
    } finally {
      _clearing = false;
    }
  }

  List<T> _readByPrefix<T>(String prefix, T Function(Map map) parse) {
    final items = <T>[];
    for (final key in _box.keys) {
      if (key is String && key.startsWith(prefix)) {
        final raw = _box.get(key);
        if (raw != null) items.add(parse(raw));
      }
    }
    return items;
  }
}
