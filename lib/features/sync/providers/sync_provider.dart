import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/hive_database.dart';
import '../../day/providers/life_day_provider.dart';
import '../../habits/data/repositories/habit_repository.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/providers/sleep_provider.dart';
import '../../journal/providers/journal_provider.dart';
import '../../mood/providers/mood_provider.dart';
import '../../profile/providers/settings_provider.dart';
import '../../thought_journal/providers/thought_provider.dart';
import '../../wellness/providers/wellness_provider.dart';
import '../../life_finance/providers/finance_provider.dart';
import '../../productivity/providers/productivity_provider.dart';
import '../data/account_isolation_guard.dart';
import '../data/firestore_sync_service.dart';

class SyncState {
  const SyncState({this.isSyncing = false, this.lastSyncedAt, this.error});

  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final String? error;

  SyncState copyWith({bool? isSyncing, DateTime? lastSyncedAt, String? error}) {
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
    habitRepository: HabitRepository(),
    sleepRepository: ref.watch(sleepRepositoryProvider),
  );
});

class SyncController extends Notifier<SyncState> {
  final _active = <Future<void>>{};

  @override
  SyncState build() => const SyncState();

  Future<bool> syncNow() async {
    if (state.isSyncing || ref.read(personalDataDeletionProvider).blocksSync) {
      return false;
    }
    return _track(_performFullSync);
  }

  bool _blocksCrossAccount(FirestoreSyncService service) {
    final prefs = ref.read(sharedPreferencesProvider);
    final result = AccountIsolationGuard.evaluate(
      recordedOwnerUid: prefs.getString(
        AccountIsolationGuard.prefsKeyLastOwnerUid,
      ),
      activeUid: service.currentUserId,
    );
    return result.isMismatch;
  }

  Future<bool> _performFullSync() async {
    final service = ref.read(firestoreSyncServiceProvider);
    if (_blocksCrossAccount(service)) {
      state = state.copyWith(
        isSyncing: false,
        error:
            'Local data belongs to a different account. Delete local data before syncing this account.',
      );
      return false;
    }
    state = state.copyWith(isSyncing: true, error: null);
    try {
      await service.syncAll();
      final uid = service.currentUserId;
      if (uid != null && uid.isNotEmpty) {
        await ref
            .read(sharedPreferencesProvider)
            .setString(AccountIsolationGuard.prefsKeyLastOwnerUid, uid);
      }
      _refreshEntries(ref);
      state = SyncState(lastSyncedAt: DateTime.now());
      return true;
    } catch (_) {
      state = state.copyWith(
        isSyncing: false,
        error: 'Sync failed. Check your connection and try again.',
      );
      return false;
    }
  }

  void runInBackground(Future<void> Function(FirestoreSyncService) action) {
    final service = ref.read(firestoreSyncServiceProvider);
    if (!service.isSignedIn ||
        ref.read(personalDataDeletionProvider).blocksSync ||
        _blocksCrossAccount(service)) {
      return;
    }
    unawaited(
      _track(() async {
        try {
          await action(service);
          state = state.copyWith(lastSyncedAt: DateTime.now(), error: null);
        } catch (_) {
          // Local entries stay available if background sync cannot complete.
        }
      }),
    );
  }

  Future<T> _track<T>(Future<T> Function() action) async {
    final done = Completer<void>();
    _active.add(done.future);
    try {
      return await action();
    } finally {
      _active.remove(done.future);
      done.complete();
    }
  }

  Future<void> _waitForIdle() async {
    await Future.wait(_active.toList());
  }

  void _clearStatus() => state = const SyncState();
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

class PersonalDataDeletion {
  const PersonalDataDeletion({
    this.pending,
    this.isDeleting = false,
    this.error,
  });

  final String? pending;
  final bool isDeleting;
  final String? error;

  bool get blocksSync => pending != null || isDeleting;

  bool canRetryFor(String? uid) =>
      pending == null || pending == PersonalDataDeletionController._scope(uid);
}

class PersonalDataDeletionController extends Notifier<PersonalDataDeletion> {
  // SharedPreferences persists the retry gate before either store is modified.
  // Keep the completed marker so startup does not seed deleted habit records.
  static const _key = 'mindspace_personal_data_deletion';
  static const _completed = 'complete';
  static const _syncTimeout = Duration(seconds: 15);

  static String _scope(String? uid) => uid == null ? 'local' : 'cloud:$uid';

  static bool shouldSeedDefaultHabits(SharedPreferences prefs) =>
      !prefs.containsKey(_key);

  @override
  PersonalDataDeletion build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_key);
    return PersonalDataDeletion(pending: saved == _completed ? null : saved);
  }

  /// Returns a completion message only after the affected stores confirm the erase.
  Future<String?> erase({required String? confirmedUid}) async {
    if (state.isDeleting) return null;
    final service = ref.read(firestoreSyncServiceProvider);
    if (!state.canRetryFor(confirmedUid) ||
        service.currentUserId != confirmedUid) {
      state = PersonalDataDeletion(
        pending: state.pending,
        error:
            'The account changed. Review the deletion details and try again.',
      );
      return null;
    }

    final prefs = ref.read(sharedPreferencesProvider);
    final sync = ref.read(syncControllerProvider.notifier);
    final scope = _scope(confirmedUid);
    // Block new sync work before the first await, including background saves.
    state = PersonalDataDeletion(pending: scope, isDeleting: true);
    var stage = _EraseStage.recordRequest;
    try {
      if (!await prefs.setString(_key, scope)) {
        throw StateError('Could not persist the deletion request.');
      }

      stage = _EraseStage.drainSync;
      await sync._waitForIdle().timeout(_syncTimeout);
      if (confirmedUid != null) {
        stage = _EraseStage.cloud;
        await service.clearAllRemoteData(expectedUid: confirmedUid);
      }
      if (service.currentUserId != confirmedUid) {
        state = PersonalDataDeletion(
          pending: scope,
          error: 'The account changed. Sign in to the original account before retrying.',
        );
        return null;
      }

      stage = _EraseStage.local;
      try {
        await ref
            .read(lifeDayRepositoryProvider)
            .duringErase(
              () => ref
                  .read(wellnessRepositoryProvider)
                  .duringErase(
                    () => ref
                        .read(productivityRepositoryProvider)
                        .duringErase(
                          () => ref
                              .read(financeRepositoryProvider)
                              .duringErase(HiveDatabase.clearAllData),
                        ),
                  ),
            );
      } finally {
        ref.read(lifeDayRevisionProvider.notifier).state++;
        ref.read(wellnessRevisionProvider.notifier).state++;
        ref.read(productivityRevisionProvider.notifier).state++;
        ref.read(financeRevisionProvider.notifier).state++;
        _refreshEntries(ref);
        ref.read(thoughtFilterProvider.notifier).reset();
        ref.read(journalSearchQueryProvider.notifier).state = '';
        sync._clearStatus();
      }

      stage = _EraseStage.recordCompletion;
      await prefs.remove(AccountIsolationGuard.prefsKeyLastOwnerUid);
      if (!await prefs.setString(_key, _completed)) {
        throw StateError('Could not persist the deletion outcome.');
      }
      state = const PersonalDataDeletion();
      return confirmedUid == null
          ? 'Wellness data deleted from this device.'
          : 'Wellness data deleted from this device and Mindspace Cloud.';
    } catch (error) {
      // The request remains pending after a partial erase or unconfirmed write.
      state = PersonalDataDeletion(
        pending: scope,
        error: _failureMessage(stage, error, hasCloud: confirmedUid != null),
      );
      return null;
    }
  }

  String _failureMessage(
    _EraseStage stage,
    Object error, {
    required bool hasCloud,
  }) {
    return switch (stage) {
      _EraseStage.recordRequest => 'Mindspace could not save the deletion request on this device. Try again.',
      _EraseStage.drainSync =>
        'Sync is still finishing. Check your connection and retry deletion.',
      _EraseStage.cloud
          when error is FirebaseException &&
              error.code == 'permission-denied' =>
        'Mindspace Cloud denied deletion. Some cloud entries may remain. Your device entries were kept.',
      _EraseStage.cloud
          when error is FirebaseException && error.code == 'unauthenticated' =>
        'Sign in to the original account to finish cloud deletion. Your device entries were kept.',
      _EraseStage.cloud => 'Cloud deletion could not be confirmed. Your device entries were kept. Check your connection, then retry.',
      _EraseStage.local =>
        hasCloud
            ? 'Cloud deletion was confirmed, but some entries may remain on this device. Retry to finish.'
            : 'Some entries may remain on this device. Retry to finish.',
      _EraseStage.recordCompletion => 'The erase finished, but Mindspace could not save its completion. Retry to release the sync pause.',
    };
  }
}

enum _EraseStage { recordRequest, drainSync, cloud, local, recordCompletion }

final personalDataDeletionProvider =
    NotifierProvider<PersonalDataDeletionController, PersonalDataDeletion>(
      PersonalDataDeletionController.new,
    );

void _refreshEntries(Ref ref) {
  ref.read(moodListProvider.notifier).refresh();
  ref.read(thoughtListProvider.notifier).refresh();
  ref.read(journalListProvider.notifier).refresh();
  ref.read(habitListProvider.notifier).refresh();
  ref.read(habitCompletionsProvider.notifier).refresh();
  ref.read(sleepListProvider.notifier).refresh();
}
