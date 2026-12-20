import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/hive_database.dart';
import '../../../core/utils/date_utils.dart';
import '../data/productivity_models.dart';
import '../data/productivity_repository.dart';

final productivityRepositoryProvider = Provider<ProductivityRepository>(
  (ref) => ProductivityRepository(HiveDatabase.productivityBox),
);

final productivityRevisionProvider = StateProvider<int>((ref) => 0);

Future<void> updateProductivity(
  WidgetRef ref,
  Future<void> Function(ProductivityRepository repo) action,
) async {
  await action(ref.read(productivityRepositoryProvider));
  ref.read(productivityRevisionProvider.notifier).state++;
}

final tasksProvider = Provider<List<TaskItem>>((ref) {
  ref.watch(productivityRevisionProvider);
  return ref.watch(productivityRepositoryProvider).getAllTasks();
});

final focusSessionsProvider = Provider<List<FocusSessionRecord>>((ref) {
  ref.watch(productivityRevisionProvider);
  return ref.watch(productivityRepositoryProvider).getFocusSessions();
});

final usageForDayProvider = Provider.autoDispose
    .family<List<DigitalUsageEntry>, String>((ref, dayKey) {
      ref.watch(productivityRevisionProvider);
      return ref.watch(productivityRepositoryProvider).getUsageForDay(dayKey);
    });

final goalsProvider = Provider<List<GoalItem>>((ref) {
  ref.watch(productivityRevisionProvider);
  return ref.watch(productivityRepositoryProvider).getGoals();
});

final booksProvider = Provider<List<BookItem>>((ref) {
  ref.watch(productivityRevisionProvider);
  return ref.watch(productivityRepositoryProvider).getBooks();
});

final learningEntriesProvider = Provider<List<LearningEntry>>((ref) {
  ref.watch(productivityRevisionProvider);
  return ref.watch(productivityRepositoryProvider).getLearningEntries();
});

final challengesProvider = Provider<List<ChallengeItem>>((ref) {
  ref.watch(productivityRevisionProvider);
  return ref.watch(productivityRepositoryProvider).getChallenges();
});

/// Controller for Focus & Digital Detox timers backed by persisted wall-clock state.
class ActiveTimerNotifier extends Notifier<PersistedTimerState> {
  @override
  PersistedTimerState build() {
    ref.watch(productivityRevisionProvider);
    final repo = ref.watch(productivityRepositoryProvider);
    final saved = repo.getActiveTimer();
    final now = DateTime.now();
    if (saved == null) return PersistedTimerState(updatedAt: now);
    final recovered = saved.recover(now);
    if (recovered.status != saved.status) {
      // Persist completed transition lazily without blocking build.
      Future.microtask(() => repo.saveActiveTimer(recovered));
    }
    return recovered;
  }

  Future<void> configure({
    required TimerKind kind,
    required String label,
    required int durationMinutes,
  }) async {
    final total = (durationMinutes.clamp(1, 240)) * 60;
    final next = PersistedTimerState(
      kind: kind,
      label: label.trim().isEmpty ? kind.label : label.trim(),
      totalSeconds: total,
      remainingSecondsAtSave: total,
      status: TimerStatus.idle,
      updatedAt: DateTime.now(),
    );
    await ref.read(productivityRepositoryProvider).saveActiveTimer(next);
    state = next;
  }

  Future<void> startOrResume() async {
    final now = DateTime.now();
    final next = state.status == TimerStatus.completed
        ? PersistedTimerState(
            kind: state.kind,
            label: state.label,
            totalSeconds: state.totalSeconds,
            remainingSecondsAtSave: state.totalSeconds,
            status: TimerStatus.running,
            startedOrResumedAt: now,
            updatedAt: now,
          )
        : state.resume(now);
    await ref.read(productivityRepositoryProvider).saveActiveTimer(next);
    state = next;
  }

  Future<void> pause() async {
    final next = state.pause(DateTime.now());
    await ref.read(productivityRepositoryProvider).saveActiveTimer(next);
    state = next;
  }

  Future<void> reset() async {
    final next = PersistedTimerState(
      kind: state.kind,
      label: state.label,
      totalSeconds: state.totalSeconds,
      remainingSecondsAtSave: state.totalSeconds,
      status: TimerStatus.idle,
      updatedAt: DateTime.now(),
    );
    await ref.read(productivityRepositoryProvider).saveActiveTimer(next);
    state = next;
  }

  Future<void> completeAndLog() async {
    if (state.status == TimerStatus.completed) return;
    final now = DateTime.now();
    final completed = PersistedTimerState(
      kind: state.kind,
      label: state.label,
      totalSeconds: state.totalSeconds,
      remainingSecondsAtSave: 0,
      status: TimerStatus.completed,
      updatedAt: now,
    );
    final repo = ref.read(productivityRepositoryProvider);
    await repo.saveActiveTimer(completed);
    await repo.saveFocusSession(
      FocusSessionRecord(
        id: const Uuid().v4(),
        dayKey: AppDateUtils.dayKey(now),
        kind: state.kind,
        label: state.label,
        durationSeconds: state.totalSeconds,
        completedAt: now,
      ),
    );
    state = completed;
    ref.read(productivityRevisionProvider.notifier).state++;
  }
}

final activeTimerProvider =
    NotifierProvider<ActiveTimerNotifier, PersistedTimerState>(
      ActiveTimerNotifier.new,
    );
