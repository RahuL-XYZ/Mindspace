import 'package:hive/hive.dart';

import '../../../../core/database/hive_database.dart';
import '../../../../core/utils/date_utils.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';

/// Repository managing [Habit] definitions and [HabitCompletion] records.
class HabitRepository {
  HabitRepository({Box<Habit>? habitBox, Box<HabitCompletion>? completionBox})
    : _habitBox = habitBox ?? HiveDatabase.habitBox,
      _completionBox = completionBox ?? HiveDatabase.habitCompletionBox;

  final Box<Habit> _habitBox;
  final Box<HabitCompletion> _completionBox;

  static const List<String> defaultHabitNames = [
    'Physical activity',
    'Meditation',
    'Journaling',
    'Drink water',
    'Limit screen time',
    'Consistent sleep',
  ];

  List<Habit> getAllHabits() {
    final items = _habitBox.values.toList();
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  Habit? getHabitById(String id) => _habitBox.get(id);

  Future<void> saveHabit(Habit habit) async {
    await _habitBox.put(habit.id, habit);
  }

  Future<void> deleteHabit(String id) async {
    await _habitBox.delete(id);
    final orphanKeys = _completionBox.values
        .where((c) => c.habitId == id)
        .map((c) => c.id)
        .toList();
    await _completionBox.deleteAll(orphanKeys);
  }

  Future<void> seedDefaultHabits() async {
    if (_habitBox.isNotEmpty) return;
    final now = DateTime.now();
    await _habitBox.putAll({
      for (final (index, name) in defaultHabitNames.indexed)
        'default_habit_$index': Habit(
          id: 'default_habit_$index',
          name: name,
          isActive: true,
          createdAt: now.add(Duration(milliseconds: index)),
        ),
    });
  }

  List<HabitCompletion> getAllCompletions() {
    return _completionBox.values.toList();
  }

  static String completionKey(String habitId, DateTime date) {
    final d = AppDateUtils.dateOnly(date);
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${habitId}_${d.year}$mm$dd';
  }

  bool isCompletedOn(String habitId, DateTime date) {
    final key = completionKey(habitId, date);
    return _completionBox.get(key)?.isCompleted ?? false;
  }

  Future<HabitCompletion> toggleCompletion(
    String habitId,
    DateTime date,
  ) async {
    final normalized = AppDateUtils.dateOnly(date);
    final key = completionKey(habitId, normalized);
    final existing = _completionBox.get(key);
    final nextValue = !(existing?.isCompleted ?? false);
    final completion = HabitCompletion(
      id: key,
      habitId: habitId,
      date: normalized,
      isCompleted: nextValue,
    );
    await _completionBox.put(key, completion);
    return completion;
  }

  int currentStreak(String habitId, {DateTime? referenceDate}) {
    final today = AppDateUtils.dateOnly(referenceDate ?? DateTime.now());
    var cursor = isCompletedOn(habitId, today)
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    var streak = 0;
    while (isCompletedOn(habitId, cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  Future<void> clear() async {
    await Future.wait([_habitBox.clear(), _completionBox.clear()]);
  }
}
