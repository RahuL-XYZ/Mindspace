import 'package:hive/hive.dart';

import 'productivity_models.dart';

/// Local-only Hive repository for Phase 3 productivity & digital discipline records.
class ProductivityRepository {
  ProductivityRepository(this._box);

  final Box<Map> _box;
  bool _clearing = false;

  static const _taskPrefix = 'task:';
  static const _activeTimerKey = 'timer:active';
  static const _sessionPrefix = 'focus_session:';
  static const _usagePrefix = 'usage:';
  static const _goalPrefix = 'goal:';
  static const _bookPrefix = 'book:';
  static const _learningPrefix = 'learning:';
  static const _challengePrefix = 'challenge:';

  void _ensureWritable() {
    if (_clearing) throw StateError('Data erase is in progress');
  }

  // ---- Tasks ----
  List<TaskItem> getAllTasks() {
    return _readByPrefix(_taskPrefix, TaskItem.fromMap)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> saveTask(TaskItem task) async {
    _ensureWritable();
    if (task.title.trim().isEmpty || task.title.length > 140) {
      throw ArgumentError('Task title must be 1-140 characters');
    }
    await _box.put('$_taskPrefix${task.id}', task.toMap());
  }

  Future<void> deleteTask(String id) async {
    _ensureWritable();
    await _box.delete('$_taskPrefix$id');
  }

  // ---- Persisted Focus & Detox Timer ----
  PersistedTimerState? getActiveTimer() {
    final raw = _box.get(_activeTimerKey);
    return raw == null ? null : PersistedTimerState.fromMap(raw);
  }

  Future<void> saveActiveTimer(PersistedTimerState state) async {
    _ensureWritable();
    if (state.totalSeconds < 1 || state.totalSeconds > 86400) {
      throw ArgumentError('Timer duration must be between 1 and 86400 seconds');
    }
    await _box.put(_activeTimerKey, state.toMap());
  }

  Future<void> clearActiveTimer() async {
    _ensureWritable();
    await _box.delete(_activeTimerKey);
  }

  // ---- Focus Sessions ----
  List<FocusSessionRecord> getFocusSessions() {
    return _readByPrefix(_sessionPrefix, FocusSessionRecord.fromMap)
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  }

  Future<void> saveFocusSession(FocusSessionRecord session) async {
    _ensureWritable();
    await _box.put('$_sessionPrefix${session.id}', session.toMap());
  }

  Future<void> deleteFocusSession(String id) async {
    _ensureWritable();
    await _box.delete('$_sessionPrefix$id');
  }

  // ---- Digital Usage ----
  List<DigitalUsageEntry> getUsageForDay(String dayKey) {
    return _readByPrefix(_usagePrefix, DigitalUsageEntry.fromMap)
        .where((e) => e.dayKey == dayKey)
        .toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveUsage(DigitalUsageEntry entry) async {
    _ensureWritable();
    if (entry.label.trim().isEmpty || entry.label.length > 80) {
      throw ArgumentError('Usage label must be 1-80 characters');
    }
    if (entry.minutes < 1 || entry.minutes > 1440) {
      throw ArgumentError('Minutes must be between 1 and 1440');
    }
    await _box.put('$_usagePrefix${entry.id}', entry.toMap());
  }

  Future<void> deleteUsage(String id) async {
    _ensureWritable();
    await _box.delete('$_usagePrefix$id');
  }

  // ---- Goals ----
  List<GoalItem> getGoals() {
    return _readByPrefix(_goalPrefix, GoalItem.fromMap);
  }

  Future<void> saveGoal(GoalItem goal) async {
    _ensureWritable();
    if (goal.title.trim().isEmpty || goal.title.length > 100) {
      throw ArgumentError('Goal title must be 1-100 characters');
    }
    if (goal.targetValue <= 0) {
      throw ArgumentError('Target value must be positive');
    }
    await _box.put('$_goalPrefix${goal.id}', goal.toMap());
  }

  Future<void> deleteGoal(String id) async {
    _ensureWritable();
    await _box.delete('$_goalPrefix$id');
  }

  // ---- Reading ----
  List<BookItem> getBooks() {
    return _readByPrefix(_bookPrefix, BookItem.fromMap)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<void> saveBook(BookItem book) async {
    _ensureWritable();
    if (book.title.trim().isEmpty || book.title.length > 120) {
      throw ArgumentError('Book title must be 1-120 characters');
    }
    if (book.totalPages < 1) {
      throw ArgumentError('Total pages must be at least 1');
    }
    await _box.put('$_bookPrefix${book.id}', book.toMap());
  }

  Future<void> deleteBook(String id) async {
    _ensureWritable();
    await _box.delete('$_bookPrefix$id');
  }

  // ---- Learning ----
  List<LearningEntry> getLearningEntries() {
    return _readByPrefix(_learningPrefix, LearningEntry.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveLearning(LearningEntry entry) async {
    _ensureWritable();
    if (entry.topic.trim().isEmpty || entry.topic.length > 120) {
      throw ArgumentError('Topic must be 1-120 characters');
    }
    if (entry.minutes < 1 || entry.minutes > 1440) {
      throw ArgumentError('Minutes must be between 1 and 1440');
    }
    await _box.put('$_learningPrefix${entry.id}', entry.toMap());
  }

  Future<void> deleteLearning(String id) async {
    _ensureWritable();
    await _box.delete('$_learningPrefix$id');
  }

  // ---- Challenges ----
  List<ChallengeItem> getChallenges() {
    return _readByPrefix(_challengePrefix, ChallengeItem.fromMap);
  }

  Future<void> saveChallenge(ChallengeItem challenge) async {
    _ensureWritable();
    if (challenge.title.trim().isEmpty || challenge.title.length > 100) {
      throw ArgumentError('Challenge title must be 1-100 characters');
    }
    if (challenge.durationDays < 1 || challenge.durationDays > 365) {
      throw ArgumentError('Duration must be 1-365 days');
    }
    await _box.put('$_challengePrefix${challenge.id}', challenge.toMap());
  }

  Future<void> deleteChallenge(String id) async {
    _ensureWritable();
    await _box.delete('$_challengePrefix$id');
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
