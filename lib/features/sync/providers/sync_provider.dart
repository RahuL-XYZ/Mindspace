import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/providers/sleep_provider.dart';
import '../../journal/providers/journal_provider.dart';
import '../../mood/providers/mood_provider.dart';
import '../../thought_journal/providers/thought_provider.dart';
import '../data/firestore_sync_service.dart';

class SyncState {
  const SyncState({
    this.isSyncing = false,
    this.lastSyncedAt,
    this.error,
  });

  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? error;

  SyncState copyWith({
    bool? isSyncing,
    DateTime? lastSyncedAt,
    String? error,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      error: error,
    );
  }
}

final firestoreSyncServiceProvider = Provider<FirestoreSyncService>((ref) {
  return FirestoreSyncService(
    moodRepository: ref.watch(moodRepositoryProvider),
    thoughtRepository: ref.watch(thoughtRepositoryProvider),
    journalRepository: ref.watch(journalRepositoryProvider),
    habitRepository: ref.watch(habitRepositoryProvider),
    sleepRepository: ref.watch(sleepRepositoryProvider),
  );
});

class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() => const SyncState();

  Future<bool> syncNow() async {
    if (state.isSyncing) return false;
    state = state.copyWith(isSyncing: true, error: null);
    try {
      await ref.read(firestoreSyncServiceProvider).syncAll();
      // Refresh all Riverpod lists after pulling any remote entries into Hive
      ref.read(moodListProvider.notifier).refresh();
      ref.read(thoughtListProvider.notifier).refresh();
      ref.read(journalListProvider.notifier).refresh();
      ref.read(habitListProvider.notifier).refresh();
      ref.read(habitCompletionsProvider.notifier).refresh();
      ref.read(sleepListProvider.notifier).refresh();

      state = SyncState(
        isSyncing: false,
        lastSyncedAt: DateTime.now(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        error: 'Sync failed. Check your connection and try again.',
      );
      return false;
    }
  }

  /// Runs a single-item or delete cloud sync in the background when signed in.
  void runInBackground(
    Future<void> Function(FirestoreSyncService sync) action,
  ) {
    final service = ref.read(firestoreSyncServiceProvider);
    if (!service.isSignedIn) return;
    unawaited(_executeBackground(service, action));
  }

  Future<void> _executeBackground(
    FirestoreSyncService service,
    Future<void> Function(FirestoreSyncService sync) action,
  ) async {
    try {
      await action(service);
      state = state.copyWith(lastSyncedAt: DateTime.now(), error: null);
    } catch (_) {
      // Keep local-first UX silent on transient offline errors.
    }
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
