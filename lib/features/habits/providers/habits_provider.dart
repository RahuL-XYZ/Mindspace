import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../sync/providers/sync_provider.dart';
import '../data/models/habit.dart';
import '../data/models/habit_completion.dart';
import '../data/repositories/habit_repository.dart';

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository();
});

class HabitsNotifier extends Notifier<List<Habit>> {
  static const _uuid = Uuid();

  @override
  List<Habit> build() {
    return ref.watch(habitRepositoryProvider).getAllHabits();
  }

  Future<void> addHabit(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final habit = Habit(
      id: _uuid.v4(),
      name: clean,
      isActive: true,
      createdAt: DateTime.now(),
    );
    await ref.read(habitRepositoryProvider).saveHabit(habit);
    state = ref.read(habitRepositoryProvider).getAllHabits();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushHabit(habit));
  }

  Future<void> renameHabit(Habit habit, String newName) async {
    final clean = newName.trim();
    if (clean.isEmpty) return;
    final updated = habit.copyWith(name: clean);
    await ref.read(habitRepositoryProvider).saveHabit(updated);
    state = ref.read(habitRepositoryProvider).getAllHabits();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushHabit(updated));
  }

  Future<void> toggleActive(Habit habit) async {
    final updated = habit.copyWith(isActive: !habit.isActive);
    await ref.read(habitRepositoryProvider).saveHabit(updated);
    state = ref.read(habitRepositoryProvider).getAllHabits();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushHabit(updated));
  }

  Future<void> deleteHabit(String id) async {
    await ref.read(habitRepositoryProvider).deleteHabit(id);
    state = ref.read(habitRepositoryProvider).getAllHabits();
    ref.read(habitCompletionsProvider.notifier).refresh();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.deleteHabit(id));
  }

  void refresh() {
    state = ref.read(habitRepositoryProvider).getAllHabits();
  }
}

final habitListProvider = NotifierProvider<HabitsNotifier, List<Habit>>(
  HabitsNotifier.new,
);

class HabitCompletionsNotifier extends Notifier<List<HabitCompletion>> {
  @override
  List<HabitCompletion> build() {
    return ref.watch(habitRepositoryProvider).getAllCompletions();
  }

  Future<void> toggle(String habitId, DateTime date) async {
    final completion =
        await ref.read(habitRepositoryProvider).toggleCompletion(habitId, date);
    state = ref.read(habitRepositoryProvider).getAllCompletions();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushHabitCompletion(completion));
  }

  void refresh() {
    state = ref.read(habitRepositoryProvider).getAllCompletions();
  }
}

final habitCompletionsProvider =
    NotifierProvider<HabitCompletionsNotifier, List<HabitCompletion>>(
  HabitCompletionsNotifier.new,
);
