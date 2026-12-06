import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../habits/data/models/habit.dart';
import '../../habits/data/models/habit_completion.dart';
import '../../habits/data/models/sleep_entry.dart';
import '../../habits/data/repositories/habit_repository.dart';
import '../../habits/data/repositories/sleep_repository.dart';
import '../../journal/data/models/journal_entry.dart';
import '../../journal/data/repositories/journal_repository.dart';
import '../../mood/data/models/mood_entry.dart';
import '../../mood/data/repositories/mood_repository.dart';
import '../../thought_journal/data/models/thought_entry.dart';
import '../../thought_journal/data/repositories/thought_repository.dart';

/// Handles two-way online synchronization between local Hive boxes and Cloud Firestore.
class FirestoreSyncService {
  FirestoreSyncService({
    required this.moodRepository,
    required this.thoughtRepository,
    required this.journalRepository,
    required this.habitRepository,
    required this.sleepRepository,
    FirebaseApp? app,
  }) : _app = app;

  final MoodRepository moodRepository;
  final ThoughtRepository thoughtRepository;
  final JournalRepository journalRepository;
  final HabitRepository habitRepository;
  final SleepRepository sleepRepository;
  final FirebaseApp? _app;

  static const _serverRead = GetOptions(source: Source.server);
  static const _requestTimeout = Duration(seconds: 15);
  static const _deletePageSize = 100;

  String? get currentUserId {
    if (Firebase.apps.isEmpty) return null;
    final app = _app;
    final auth = app == null
        ? FirebaseAuth.instance
        : FirebaseAuth.instanceFor(app: app);
    return auth.currentUser?.uid;
  }

  FirebaseFirestore get _firestore {
    final app = _app;
    return app == null
        ? FirebaseFirestore.instance
        : FirebaseFirestore.instanceFor(app: app);
  }

  DocumentReference<Map<String, dynamic>>? _userDoc() {
    final uid = currentUserId;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid);
  }

  bool get isSignedIn => currentUserId != null;

  /// Performs a full two-way merge between local Hive storage and Firestore.
  Future<void> syncAll() async {
    final userDoc = _userDoc();
    if (userDoc == null) return;

    await Future.wait([
      _syncMoods(userDoc),
      _syncThoughts(userDoc),
      _syncJournals(userDoc),
      _syncHabits(userDoc),
      _syncHabitCompletions(userDoc),
      _syncSleep(userDoc),
    ]);
  }

  Future<void> pushMood(MoodEntry entry) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc
        .collection('moods')
        .doc(entry.id)
        .set(_moodToMap(entry), SetOptions(merge: true));
  }

  Future<void> pushThought(ThoughtEntry entry) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc
        .collection('thoughts')
        .doc(entry.id)
        .set(_thoughtToMap(entry), SetOptions(merge: true));
  }

  Future<void> pushJournal(JournalEntry entry) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc
        .collection('journals')
        .doc(entry.id)
        .set(_journalToMap(entry), SetOptions(merge: true));
  }

  Future<void> pushHabit(Habit habit) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc
        .collection('habits')
        .doc(habit.id)
        .set(_habitToMap(habit), SetOptions(merge: true));
  }

  Future<void> pushHabitCompletion(HabitCompletion completion) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc
        .collection('habit_completions')
        .doc(completion.id)
        .set(_completionToMap(completion), SetOptions(merge: true));
  }

  Future<void> pushSleep(SleepEntry entry) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc
        .collection('sleep')
        .doc(entry.id)
        .set(_sleepToMap(entry), SetOptions(merge: true));
  }

  Future<void> deleteMood(String id) => _deleteDoc('moods', id);

  Future<void> deleteThought(String id) => _deleteDoc('thoughts', id);

  Future<void> deleteJournal(String id) => _deleteDoc('journals', id);

  Future<void> deleteSleep(String id) => _deleteDoc('sleep', id);

  Future<void> deleteHabit(String id) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    final batch = _firestore.batch();
    batch.delete(userDoc.collection('habits').doc(id));
    final completions = await userDoc
        .collection('habit_completions')
        .where('habitId', isEqualTo: id)
        .get();
    for (final doc in completions.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> clearAllRemoteData({required String expectedUid}) async {
    void verifyAccount() {
      if (currentUserId != expectedUid) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unauthenticated',
        );
      }
    }

    verifyAccount();
    final firestore = _firestore;
    final userDoc = firestore.collection('users').doc(expectedUid);
    // Includes SDK writes queued before a restart or an earlier timed-out attempt.
    await firestore.waitForPendingWrites().timeout(_requestTimeout);
    const collections = [
      'moods',
      'thoughts',
      'journals',
      'habits',
      'habit_completions',
      'sleep',
    ];
    for (final name in collections) {
      final page = userDoc.collection(name).limit(_deletePageSize);
      while (true) {
        verifyAccount();
        final snapshot = await page.get(_serverRead).timeout(_requestTimeout);
        verifyAccount();
        if (snapshot.metadata.hasPendingWrites) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'unavailable',
          );
        }
        if (snapshot.docs.isEmpty) break;
        final batch = firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit().timeout(_requestTimeout);
      }
    }
    verifyAccount();
  }

  Future<void> _deleteDoc(String collection, String id) async {
    final userDoc = _userDoc();
    if (userDoc == null) return;
    await userDoc.collection(collection).doc(id).delete();
  }

  Future<void> _syncMoods(
    DocumentReference<Map<String, dynamic>> userDoc,
  ) async {
    final col = userDoc.collection('moods');
    final local = moodRepository.getAll();
    final remoteSnap = await col.get(_serverRead);
    final remoteIds = <String>{};

    for (final doc in remoteSnap.docs) {
      remoteIds.add(doc.id);
      if (moodRepository.getById(doc.id) == null) {
        final d = doc.data();
        await moodRepository.save(
          MoodEntry(
            id: doc.id,
            moodIndex: (d['moodIndex'] as num?)?.toInt() ?? 2,
            emotionIndices: ((d['emotionIndices'] as List?) ?? []).cast<int>(),
            note: d['note'] as String?,
            intensity: (d['intensity'] as num?)?.toInt() ?? 5,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              (d['createdAtMs'] as num?)?.toInt() ?? 0,
            ),
          ),
        );
      }
    }

    for (final entry in local) {
      if (!remoteIds.contains(entry.id)) {
        await col.doc(entry.id).set(_moodToMap(entry), SetOptions(merge: true));
      }
    }
  }

  Future<void> _syncThoughts(
    DocumentReference<Map<String, dynamic>> userDoc,
  ) async {
    final col = userDoc.collection('thoughts');
    final localMap = {for (final t in thoughtRepository.getAll()) t.id: t};
    final remoteSnap = await col.get(_serverRead);

    for (final doc in remoteSnap.docs) {
      final d = doc.data();
      final remoteUpdatedMs = (d['updatedAtMs'] as num?)?.toInt() ?? 0;
      final local = localMap[doc.id];
      if (local == null ||
          remoteUpdatedMs > local.updatedAt.millisecondsSinceEpoch) {
        await thoughtRepository.save(
          ThoughtEntry(
            id: doc.id,
            title: (d['title'] as String?) ?? '',
            thought: (d['thought'] as String?) ?? '',
            triggerIndex: (d['triggerIndex'] as num?)?.toInt() ?? 7,
            emotionIndex: (d['emotionIndex'] as num?)?.toInt() ?? 6,
            intensityBefore: (d['intensityBefore'] as num?)?.toInt() ?? 5,
            fearedOutcome: d['fearedOutcome'] as String?,
            supportingEvidence: d['supportingEvidence'] as String?,
            opposingEvidence: d['opposingEvidence'] as String?,
            alternativePerspective: d['alternativePerspective'] as String?,
            balancedThought: d['balancedThought'] as String?,
            intensityAfter: (d['intensityAfter'] as num?)?.toInt(),
            notes: d['notes'] as String?,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              (d['createdAtMs'] as num?)?.toInt() ?? 0,
            ),
            updatedAt: DateTime.fromMillisecondsSinceEpoch(remoteUpdatedMs),
          ),
        );
      }
    }

    final remoteIds = {for (final d in remoteSnap.docs) d.id: d.data()};
    for (final entry in localMap.values) {
      final remoteData = remoteIds[entry.id];
      final remoteUpdatedMs =
          (remoteData?['updatedAtMs'] as num?)?.toInt() ?? -1;
      if (entry.updatedAt.millisecondsSinceEpoch > remoteUpdatedMs) {
        await col
            .doc(entry.id)
            .set(_thoughtToMap(entry), SetOptions(merge: true));
      }
    }
  }

  Future<void> _syncJournals(
    DocumentReference<Map<String, dynamic>> userDoc,
  ) async {
    final col = userDoc.collection('journals');
    final localMap = {for (final j in journalRepository.getAll()) j.id: j};
    final remoteSnap = await col.get(_serverRead);

    for (final doc in remoteSnap.docs) {
      final d = doc.data();
      final remoteUpdatedMs = (d['updatedAtMs'] as num?)?.toInt() ?? 0;
      final local = localMap[doc.id];
      if (local == null ||
          remoteUpdatedMs > local.updatedAt.millisecondsSinceEpoch) {
        await journalRepository.save(
          JournalEntry(
            id: doc.id,
            content: (d['content'] as String?) ?? '',
            gratitude: d['gratitude'] as String?,
            highlights: d['highlights'] as String?,
            challenges: d['challenges'] as String?,
            lessons: d['lessons'] as String?,
            bothering: d['bothering'] as String?,
            tomorrow: d['tomorrow'] as String?,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              (d['createdAtMs'] as num?)?.toInt() ?? 0,
            ),
            updatedAt: DateTime.fromMillisecondsSinceEpoch(remoteUpdatedMs),
          ),
        );
      }
    }

    final remoteIds = {for (final d in remoteSnap.docs) d.id: d.data()};
    for (final entry in localMap.values) {
      final remoteData = remoteIds[entry.id];
      final remoteUpdatedMs =
          (remoteData?['updatedAtMs'] as num?)?.toInt() ?? -1;
      if (entry.updatedAt.millisecondsSinceEpoch > remoteUpdatedMs) {
        await col
            .doc(entry.id)
            .set(_journalToMap(entry), SetOptions(merge: true));
      }
    }
  }

  Future<void> _syncHabits(
    DocumentReference<Map<String, dynamic>> userDoc,
  ) async {
    final col = userDoc.collection('habits');
    final local = habitRepository.getAllHabits();
    final remoteSnap = await col.get(_serverRead);
    final remoteIds = <String>{};

    for (final doc in remoteSnap.docs) {
      remoteIds.add(doc.id);
      if (habitRepository.getHabitById(doc.id) == null) {
        final d = doc.data();
        await habitRepository.saveHabit(
          Habit(
            id: doc.id,
            name: (d['name'] as String?) ?? '',
            isActive: (d['isActive'] as bool?) ?? true,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              (d['createdAtMs'] as num?)?.toInt() ?? 0,
            ),
          ),
        );
      }
    }

    for (final habit in local) {
      if (!remoteIds.contains(habit.id)) {
        await col
            .doc(habit.id)
            .set(_habitToMap(habit), SetOptions(merge: true));
      }
    }
  }

  Future<void> _syncHabitCompletions(
    DocumentReference<Map<String, dynamic>> userDoc,
  ) async {
    final col = userDoc.collection('habit_completions');
    final local = habitRepository.getAllCompletions();
    final localMap = {for (final c in local) c.id: c};
    final remoteSnap = await col.get(_serverRead);
    final remoteIds = <String>{};

    for (final doc in remoteSnap.docs) {
      remoteIds.add(doc.id);
      if (!localMap.containsKey(doc.id)) {
        final d = doc.data();
        final habitId = (d['habitId'] as String?) ?? '';
        final date = DateTime.fromMillisecondsSinceEpoch(
          (d['dateMs'] as num?)?.toInt() ?? 0,
        );
        final isCompleted = (d['isCompleted'] as bool?) ?? false;
        if (isCompleted && !habitRepository.isCompletedOn(habitId, date)) {
          await habitRepository.toggleCompletion(habitId, date);
        }
      }
    }

    for (final c in local) {
      if (!remoteIds.contains(c.id)) {
        await col.doc(c.id).set(_completionToMap(c), SetOptions(merge: true));
      }
    }
  }

  Future<void> _syncSleep(
    DocumentReference<Map<String, dynamic>> userDoc,
  ) async {
    final col = userDoc.collection('sleep');
    final local = sleepRepository.getAll();
    final remoteSnap = await col.get(_serverRead);
    final remoteIds = <String>{};

    for (final doc in remoteSnap.docs) {
      remoteIds.add(doc.id);
      if (sleepRepository.getById(doc.id) == null) {
        final d = doc.data();
        await sleepRepository.save(
          SleepEntry(
            id: doc.id,
            sleepTime: DateTime.fromMillisecondsSinceEpoch(
              (d['sleepTimeMs'] as num?)?.toInt() ?? 0,
            ),
            wakeTime: DateTime.fromMillisecondsSinceEpoch(
              (d['wakeTimeMs'] as num?)?.toInt() ?? 0,
            ),
            duration: (d['duration'] as num?)?.toDouble() ?? 0.0,
            quality: (d['quality'] as num?)?.toInt() ?? 3,
            date: DateTime.fromMillisecondsSinceEpoch(
              (d['dateMs'] as num?)?.toInt() ?? 0,
            ),
          ),
        );
      }
    }

    for (final s in local) {
      if (!remoteIds.contains(s.id)) {
        await col.doc(s.id).set(_sleepToMap(s), SetOptions(merge: true));
      }
    }
  }

  Map<String, dynamic> _moodToMap(MoodEntry e) => {
    'moodIndex': e.moodIndex,
    'emotionIndices': e.emotionIndices,
    'note': e.note,
    'intensity': e.intensity,
    'createdAtMs': e.createdAt.millisecondsSinceEpoch,
  };

  Map<String, dynamic> _thoughtToMap(ThoughtEntry e) => {
    'title': e.title,
    'thought': e.thought,
    'triggerIndex': e.triggerIndex,
    'emotionIndex': e.emotionIndex,
    'intensityBefore': e.intensityBefore,
    'fearedOutcome': e.fearedOutcome,
    'supportingEvidence': e.supportingEvidence,
    'opposingEvidence': e.opposingEvidence,
    'alternativePerspective': e.alternativePerspective,
    'balancedThought': e.balancedThought,
    'intensityAfter': e.intensityAfter,
    'notes': e.notes,
    'createdAtMs': e.createdAt.millisecondsSinceEpoch,
    'updatedAtMs': e.updatedAt.millisecondsSinceEpoch,
  };

  Map<String, dynamic> _journalToMap(JournalEntry e) => {
    'content': e.content,
    'gratitude': e.gratitude,
    'highlights': e.highlights,
    'challenges': e.challenges,
    'lessons': e.lessons,
    'bothering': e.bothering,
    'tomorrow': e.tomorrow,
    'createdAtMs': e.createdAt.millisecondsSinceEpoch,
    'updatedAtMs': e.updatedAt.millisecondsSinceEpoch,
  };

  Map<String, dynamic> _habitToMap(Habit h) => {
    'name': h.name,
    'isActive': h.isActive,
    'createdAtMs': h.createdAt.millisecondsSinceEpoch,
  };

  Map<String, dynamic> _completionToMap(HabitCompletion c) => {
    'habitId': c.habitId,
    'dateMs': c.date.millisecondsSinceEpoch,
    'isCompleted': c.isCompleted,
  };

  Map<String, dynamic> _sleepToMap(SleepEntry s) => {
    'sleepTimeMs': s.sleepTime.millisecondsSinceEpoch,
    'wakeTimeMs': s.wakeTime.millisecondsSinceEpoch,
    'duration': s.duration,
    'quality': s.quality,
    'dateMs': s.date.millisecondsSinceEpoch,
  };
}
