import 'package:flutter/foundation.dart';

import '../../../core/utils/date_utils.dart';

enum TaskRecurrence {
  none('Once'),
  daily('Daily'),
  weekdays('Weekdays'),
  weekly('Weekly');

  const TaskRecurrence(this.label);
  final String label;
}

enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);
  final String label;
}

@immutable
class TaskSubtask {
  const TaskSubtask({
    required this.id,
    required this.title,
    this.completed = false,
  });

  final String id;
  final String title;
  final bool completed;

  TaskSubtask copyWith({bool? completed, String? title}) => TaskSubtask(
    id: id,
    title: title ?? this.title,
    completed: completed ?? this.completed,
  );

  factory TaskSubtask.fromMap(Map map) => TaskSubtask(
    id: map['id'] as String,
    title: map['title'] as String,
    completed: map['completed'] as bool? ?? false,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'completed': completed,
  };
}

@immutable
class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.dueDayKey,
    this.priority = TaskPriority.medium,
    this.recurrence = TaskRecurrence.none,
    this.subtasks = const [],
    this.completedOccurrenceIds = const {},
    required this.createdAt,
    this.note,
  });

  final String id;
  final String title;
  final String dueDayKey;
  final TaskPriority priority;
  final TaskRecurrence recurrence;
  final List<TaskSubtask> subtasks;
  final Set<String> completedOccurrenceIds;
  final DateTime createdAt;
  final String? note;

  /// Stable occurrence ID for a calendar day.
  /// Recurring tasks get `<taskId>::<YYYY-MM-DD>` so each day tracks independently.
  String occurrenceIdForDay(String dayKey) =>
      recurrence == TaskRecurrence.none ? id : '$id::$dayKey';

  bool isCompletedOn(String dayKey) =>
      completedOccurrenceIds.contains(occurrenceIdForDay(dayKey));

  bool isScheduledOn(DateTime date) {
    final day = AppDateUtils.dateOnly(date);
    final start = AppDateUtils.parseDay(dueDayKey);
    if (start == null) return false;
    if (day.isBefore(start)) return false;
    return switch (recurrence) {
      TaskRecurrence.none => AppDateUtils.dayKey(day) == dueDayKey,
      TaskRecurrence.daily => true,
      TaskRecurrence.weekdays => day.weekday >= 1 && day.weekday <= 5,
      TaskRecurrence.weekly => day.weekday == start.weekday,
    };
  }

  TaskItem toggleCompletionForDay(String dayKey) {
    final occId = occurrenceIdForDay(dayKey);
    final next = {...completedOccurrenceIds};
    if (!next.add(occId)) next.remove(occId);
    return copyWith(completedOccurrenceIds: Set.unmodifiable(next));
  }

  TaskItem copyWith({
    String? title,
    String? dueDayKey,
    TaskPriority? priority,
    TaskRecurrence? recurrence,
    List<TaskSubtask>? subtasks,
    Set<String>? completedOccurrenceIds,
    String? note,
  }) => TaskItem(
    id: id,
    title: title ?? this.title,
    dueDayKey: dueDayKey ?? this.dueDayKey,
    priority: priority ?? this.priority,
    recurrence: recurrence ?? this.recurrence,
    subtasks: subtasks ?? this.subtasks,
    completedOccurrenceIds:
        completedOccurrenceIds ?? this.completedOccurrenceIds,
    createdAt: createdAt,
    note: note ?? this.note,
  );

  factory TaskItem.fromMap(Map map) {
    if (map['version'] != 1) throw const FormatException('Unknown task version');
    return TaskItem(
      id: map['id'] as String,
      title: map['title'] as String,
      dueDayKey: map['dueDayKey'] as String,
      priority: TaskPriority.values.byName(map['priority'] as String),
      recurrence: TaskRecurrence.values.byName(map['recurrence'] as String),
      subtasks: List.unmodifiable(
        (map['subtasks'] as List? ?? const []).map(
          (item) => TaskSubtask.fromMap(item as Map),
        ),
      ),
      completedOccurrenceIds: Set.unmodifiable(
        (map['completedOccurrenceIds'] as List? ?? const []).cast<String>(),
      ),
      createdAt: map['createdAt'] as DateTime,
      note: map['note'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'title': title,
    'dueDayKey': dueDayKey,
    'priority': priority.name,
    'recurrence': recurrence.name,
    'subtasks': subtasks.map((s) => s.toMap()).toList(),
    'completedOccurrenceIds': completedOccurrenceIds.toList(),
    'createdAt': createdAt,
    'note': note,
  };
}

enum TimerKind {
  focus('Focus timer'),
  detox('Digital detox');

  const TimerKind(this.label);
  final String label;
}

enum TimerStatus { idle, running, paused, completed }

@immutable
class PersistedTimerState {
  const PersistedTimerState({
    this.kind = TimerKind.focus,
    this.label = 'Deep focus',
    this.totalSeconds = 25 * 60,
    this.remainingSecondsAtSave = 25 * 60,
    this.status = TimerStatus.idle,
    this.startedOrResumedAt,
    required this.updatedAt,
  });

  final TimerKind kind;
  final String label;
  final int totalSeconds;
  final int remainingSecondsAtSave;
  final TimerStatus status;
  final DateTime? startedOrResumedAt;
  final DateTime updatedAt;

  /// Computes live remaining seconds using wall-clock elapsed time when running.
  int effectiveRemainingSeconds(DateTime now) {
    if (status != TimerStatus.running || startedOrResumedAt == null) {
      return remainingSecondsAtSave.clamp(0, totalSeconds);
    }
    final elapsed = now.difference(startedOrResumedAt!).inSeconds;
    final safeElapsed = elapsed < 0 ? 0 : elapsed;
    return (remainingSecondsAtSave - safeElapsed).clamp(0, totalSeconds);
  }

  /// Recovers timer state after app pause, backgrounding, or restart.
  PersistedTimerState recover(DateTime now) {
    if (status != TimerStatus.running) return this;
    final remaining = effectiveRemainingSeconds(now);
    if (remaining == 0) {
      return PersistedTimerState(
        kind: kind,
        label: label,
        totalSeconds: totalSeconds,
        remainingSecondsAtSave: 0,
        status: TimerStatus.completed,
        startedOrResumedAt: null,
        updatedAt: now,
      );
    }
    return this;
  }

  PersistedTimerState pause(DateTime now) {
    if (status != TimerStatus.running) return this;
    final remaining = effectiveRemainingSeconds(now);
    return PersistedTimerState(
      kind: kind,
      label: label,
      totalSeconds: totalSeconds,
      remainingSecondsAtSave: remaining,
      status: remaining == 0 ? TimerStatus.completed : TimerStatus.paused,
      startedOrResumedAt: null,
      updatedAt: now,
    );
  }

  PersistedTimerState resume(DateTime now) {
    final remaining = remainingSecondsAtSave.clamp(0, totalSeconds);
    if (remaining == 0) return this;
    return PersistedTimerState(
      kind: kind,
      label: label,
      totalSeconds: totalSeconds,
      remainingSecondsAtSave: remaining,
      status: TimerStatus.running,
      startedOrResumedAt: now,
      updatedAt: now,
    );
  }

  factory PersistedTimerState.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown timer state version');
    }
    return PersistedTimerState(
      kind: TimerKind.values.byName(map['kind'] as String),
      label: map['label'] as String,
      totalSeconds: map['totalSeconds'] as int,
      remainingSecondsAtSave: map['remainingSecondsAtSave'] as int,
      status: TimerStatus.values.byName(map['status'] as String),
      startedOrResumedAt: map['startedOrResumedAt'] as DateTime?,
      updatedAt: map['updatedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'kind': kind.name,
    'label': label,
    'totalSeconds': totalSeconds,
    'remainingSecondsAtSave': remainingSecondsAtSave,
    'status': status.name,
    'startedOrResumedAt': startedOrResumedAt,
    'updatedAt': updatedAt,
  };
}

@immutable
class FocusSessionRecord {
  const FocusSessionRecord({
    required this.id,
    required this.dayKey,
    required this.kind,
    required this.label,
    required this.durationSeconds,
    required this.completedAt,
  });

  final String id;
  final String dayKey;
  final TimerKind kind;
  final String label;
  final int durationSeconds;
  final DateTime completedAt;

  factory FocusSessionRecord.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown focus session version');
    }
    return FocusSessionRecord(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      kind: TimerKind.values.byName(map['kind'] as String),
      label: map['label'] as String,
      durationSeconds: map['durationSeconds'] as int,
      completedAt: map['completedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'kind': kind.name,
    'label': label,
    'durationSeconds': durationSeconds,
    'completedAt': completedAt,
  };
}

enum UsageCategory {
  social('Social'),
  video('Video'),
  gaming('Gaming'),
  messaging('Messaging'),
  browsing('Browsing'),
  other('Other');

  const UsageCategory(this.label);
  final String label;
}

@immutable
class DigitalUsageEntry {
  const DigitalUsageEntry({
    required this.id,
    required this.dayKey,
    required this.category,
    required this.label,
    required this.minutes,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final UsageCategory category;
  final String label;
  final int minutes;
  final DateTime recordedAt;

  factory DigitalUsageEntry.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown digital usage version');
    }
    return DigitalUsageEntry(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      category: UsageCategory.values.byName(map['category'] as String),
      label: map['label'] as String,
      minutes: map['minutes'] as int,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'category': category.name,
    'label': label,
    'minutes': minutes,
    'recordedAt': recordedAt,
  };
}

@immutable
class GoalItem {
  const GoalItem({
    required this.id,
    required this.title,
    required this.targetValue,
    this.currentValue = 0,
    required this.unit,
    this.completed = false,
  });

  final String id;
  final String title;
  final double targetValue;
  final double currentValue;
  final String unit;
  final bool completed;

  double get progress =>
      targetValue <= 0 ? 0 : (currentValue / targetValue).clamp(0.0, 1.0);

  GoalItem copyWith({double? currentValue, bool? completed}) => GoalItem(
    id: id,
    title: title,
    targetValue: targetValue,
    currentValue: currentValue ?? this.currentValue,
    unit: unit,
    completed: completed ?? this.completed,
  );

  factory GoalItem.fromMap(Map map) {
    if (map['version'] != 1) throw const FormatException('Unknown goal version');
    return GoalItem(
      id: map['id'] as String,
      title: map['title'] as String,
      targetValue: (map['targetValue'] as num).toDouble(),
      currentValue: (map['currentValue'] as num).toDouble(),
      unit: map['unit'] as String,
      completed: map['completed'] as bool? ?? false,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'title': title,
    'targetValue': targetValue,
    'currentValue': currentValue,
    'unit': unit,
    'completed': completed,
  };
}

enum BookStatus {
  wantToRead('Want to read'),
  reading('Reading'),
  finished('Finished');

  const BookStatus(this.label);
  final String label;
}

@immutable
class BookItem {
  const BookItem({
    required this.id,
    required this.title,
    required this.author,
    required this.totalPages,
    this.currentPage = 0,
    this.status = BookStatus.reading,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String author;
  final int totalPages;
  final int currentPage;
  final BookStatus status;
  final DateTime updatedAt;

  double get progress =>
      totalPages <= 0 ? 0 : (currentPage / totalPages).clamp(0.0, 1.0);

  BookItem copyWith({int? currentPage, BookStatus? status, DateTime? updatedAt}) =>
      BookItem(
        id: id,
        title: title,
        author: author,
        totalPages: totalPages,
        currentPage: currentPage ?? this.currentPage,
        status: status ?? this.status,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory BookItem.fromMap(Map map) {
    if (map['version'] != 1) throw const FormatException('Unknown book version');
    return BookItem(
      id: map['id'] as String,
      title: map['title'] as String,
      author: map['author'] as String,
      totalPages: map['totalPages'] as int,
      currentPage: map['currentPage'] as int? ?? 0,
      status: BookStatus.values.byName(map['status'] as String),
      updatedAt: map['updatedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'title': title,
    'author': author,
    'totalPages': totalPages,
    'currentPage': currentPage,
    'status': status.name,
    'updatedAt': updatedAt,
  };
}

@immutable
class LearningEntry {
  const LearningEntry({
    required this.id,
    required this.dayKey,
    required this.topic,
    required this.minutes,
    this.note,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final String topic;
  final int minutes;
  final String? note;
  final DateTime recordedAt;

  factory LearningEntry.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown learning version');
    }
    return LearningEntry(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      topic: map['topic'] as String,
      minutes: map['minutes'] as int,
      note: map['note'] as String?,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'topic': topic,
    'minutes': minutes,
    'note': note,
    'recordedAt': recordedAt,
  };
}

@immutable
class ChallengeItem {
  const ChallengeItem({
    required this.id,
    required this.title,
    required this.startDayKey,
    required this.durationDays,
    this.completedDayKeys = const {},
  });

  final String id;
  final String title;
  final String startDayKey;
  final int durationDays;
  final Set<String> completedDayKeys;

  int get completedCount => completedDayKeys.length;
  bool get isComplete => completedCount >= durationDays;
  double get progress =>
      durationDays <= 0 ? 0 : (completedCount / durationDays).clamp(0.0, 1.0);

  ChallengeItem toggleDay(String dayKey) {
    final next = {...completedDayKeys};
    if (!next.add(dayKey)) next.remove(dayKey);
    return ChallengeItem(
      id: id,
      title: title,
      startDayKey: startDayKey,
      durationDays: durationDays,
      completedDayKeys: Set.unmodifiable(next),
    );
  }

  factory ChallengeItem.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown challenge version');
    }
    return ChallengeItem(
      id: map['id'] as String,
      title: map['title'] as String,
      startDayKey: map['startDayKey'] as String,
      durationDays: map['durationDays'] as int,
      completedDayKeys: Set.unmodifiable(
        (map['completedDayKeys'] as List? ?? const []).cast<String>(),
      ),
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'title': title,
    'startDayKey': startDayKey,
    'durationDays': durationDays,
    'completedDayKeys': completedDayKeys.toList(),
  };
}
