import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/hive_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../sync/providers/sync_provider.dart';
import '../data/models/habit.dart';
import '../data/models/habit_completion.dart';
import '../data/models/habit_schedule.dart';
import '../data/repositories/habit_repository.dart';

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository(
    localHabits: HiveDatabase.localHabitBox,
    localCompletions: HiveDatabase.localHabitCompletionBox,
  );
});

class HabitsNotifier extends Notifier<List<Habit>> {
  @override
  List<Habit> build() => ref.watch(habitRepositoryProvider).getAllHabits();

  Future<void> save(Habit habit) async {
    await ref.read(habitRepositoryProvider).saveLocalHabit(habit);
    refresh();
  }

  Future<void> deleteHabit(String id) async {
    final repository = ref.read(habitRepositoryProvider);
    final legacy = repository.isLegacyHabit(id);
    await repository.deleteHabit(id);
    refresh();
    ref.read(habitCompletionsProvider.notifier).refresh();
    if (legacy) {
      ref
          .read(syncControllerProvider.notifier)
          .runInBackground((s) => s.deleteHabit(id));
    }
  }

  void refresh() => state = ref.read(habitRepositoryProvider).getAllHabits();
}

final habitListProvider = NotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

class HabitCompletionsNotifier extends Notifier<List<HabitCompletion>> {
  @override
  List<HabitCompletion> build() =>
      ref.watch(habitRepositoryProvider).getAllCompletions();

  Future<void> record(
    Habit habit,
    DateTime date, {
    bool completed = false,
    double? value,
    HabitDayOverride? dayOverride,
  }) async {
    final day = AppDateUtils.dateOnly(date);
    if (day.isAfter(AppDateUtils.dateOnly(DateTime.now())) ||
        (value != null && (!value.isFinite || value < 0))) {
      throw ArgumentError('Invalid habit entry');
    }
    final repository = ref.read(habitRepositoryProvider);
    final key = HabitRepository.completionKey(habit.id, day);
    final schedule = habit.scheduleOn(AppDateUtils.dayKey(day));
    if (value != null &&
        schedule.measure == HabitMeasure.percentage &&
        value > 100) {
      throw ArgumentError('A percentage must be between 0 and 100');
    }
    final previous = repository.completionById(key);
    final keepReading =
        dayOverride == HabitDayOverride.rest ||
        dayOverride == HabitDayOverride.skipped ||
        (dayOverride == HabitDayOverride.cleared &&
            previous?.dayOverride != null &&
            previous!.dayOverride != HabitDayOverride.cleared);
    final entry = HabitCompletion(
      id: key,
      habitId: habit.id,
      date: day,
      isCompleted: keepReading
          ? previous?.isCompleted ?? false
          : value == null
          ? completed
          : (schedule.maximum
                ? value <= schedule.target
                : value >= schedule.target),
      value: keepReading ? previous?.value : value,
      dayOverride: keepReading && dayOverride == HabitDayOverride.cleared
          ? (previous?.value == null && previous?.isCompleted != true
                ? HabitDayOverride.cleared
                : null)
          : dayOverride,
    );
    final local =
        repository.hasLocalHabit(habit.id) ||
        repository.hasLocalCompletion(key) ||
        value != null ||
        dayOverride != null;
    await repository.saveCompletion(entry, local: local);
    refresh();
    if (!local) {
      ref
          .read(syncControllerProvider.notifier)
          .runInBackground((s) => s.pushHabitCompletion(entry));
    }
  }

  void refresh() =>
      state = ref.read(habitRepositoryProvider).getAllCompletions();
}

final habitCompletionsProvider =
    NotifierProvider<HabitCompletionsNotifier, List<HabitCompletion>>(
      HabitCompletionsNotifier.new,
    );
