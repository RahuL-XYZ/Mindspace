import 'package:hive/hive.dart';
import '../../../../core/database/hive_database.dart';
import '../../../../core/utils/date_utils.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';

/// Repository managing [Habit] definitions and [HabitCompletion] records.
class HabitRepository {
  HabitRepository({
    Box<Habit>? habitBox,
    Box<HabitCompletion>? completionBox,
  })  : _habitBox = habitBox ?? HiveDatabase.habitBox,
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

  List<Habit> getActiveHabits() {
    return getAllHabits().where((h) => h.isActive).toList();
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
    for (final key in orphanKeys) {
      await _completionBox.delete(key);
    }
  }

  Future<void> seedDefaultHabits() async {
    if (_habitBox.isNotEmpty) return;
    final now = DateTime.now();
    for (var i = 0; i < defaultHabitNames.length; i++) {
      final habit = Habit(
        id: 'default_habit_$i',
        name: defaultHabitNames[i],
        isActive: true,
        createdAt: now.add(Duration(milliseconds: i)),
      );
      await _habitBox.put(habit.id, habit);
    }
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

  Future<HabitCompletion> toggleCompletion(String habitId, DateTime date) async {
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
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (isCompletedOn(habitId, cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> clear() async {
    await Future.wait([
      _habitBox.clear(),
      _completionBox.clear(),
    ]);
  }
}
