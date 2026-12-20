import '../../../core/utils/date_utils.dart';
import '../../day/data/life_category.dart';
import 'models/habit.dart';
import 'models/habit_completion.dart';
import 'models/habit_schedule.dart';
import 'repositories/habit_repository.dart';

enum HabitDayState {
  outsideSchedule('Not scheduled'),
  unknown('No entry'),
  incomplete('Incomplete'),
  partial('In progress'),
  completed('Complete'),
  skipped('Skipped'),
  rest('Rest day');

  const HabitDayState(this.label);
  final String label;

  bool get eligible => this != outsideSchedule && this != rest;
}

typedef HabitMetricReader = double? Function(HabitMetric, DateTime);

class HabitDayProgress {
  const HabitDayProgress(this.state, this.schedule, this.entry, this.value);

  final HabitDayState state;
  final HabitSchedule schedule;
  final HabitCompletion? entry;
  final double? value;
}

class HabitTotals {
  const HabitTotals(this.eligible, this.completed, this.unknown);

  final int eligible;
  final int completed;
  final int unknown;

  double? get fraction => eligible == 0 ? null : completed / eligible;
}

class HabitProgress {
  HabitProgress(this.habits, List<HabitCompletion> entries, this._metric)
    : _entries = {for (final entry in entries) entry.id: entry};

  final List<Habit> habits;
  final Map<String, HabitCompletion> _entries;
  final HabitMetricReader _metric;

  HabitDayProgress on(Habit habit, DateTime day) {
    final dayKey = AppDateUtils.dayKey(day);
    final schedule = habit.scheduleOn(dayKey);
    final entry = _entries[HabitRepository.completionKey(habit.id, day)];
    final legacyHistory = schedule.effectiveDay.isEmpty && entry != null;
    if (schedule.status != HabitStatus.active ||
        (!legacyHistory && dayKey.compareTo(schedule.startDay) < 0) ||
        (schedule.endDay != null && dayKey.compareTo(schedule.endDay!) > 0) ||
        !schedule.weekdays.contains(day.weekday)) {
      return HabitDayProgress(
        HabitDayState.outsideSchedule,
        schedule,
        entry,
        null,
      );
    }
    if (entry?.dayOverride == HabitDayOverride.rest) {
      return HabitDayProgress(HabitDayState.rest, schedule, entry, null);
    }
    if (entry?.dayOverride == HabitDayOverride.skipped) {
      return HabitDayProgress(HabitDayState.skipped, schedule, entry, null);
    }
    final metric = schedule.metric;
    final value = metric == null ? entry?.value : _metric(metric, day);
    if (value != null) {
      final complete = schedule.maximum
          ? value <= schedule.target
          : value >= schedule.target;
      final state = complete
          ? HabitDayState.completed
          : (value > 0 && !schedule.maximum
                ? HabitDayState.partial
                : HabitDayState.incomplete);
      return HabitDayProgress(state, schedule, entry, value);
    }
    final state =
        metric != null ||
            entry == null ||
            entry.dayOverride == HabitDayOverride.cleared
        ? HabitDayState.unknown
        : entry.isCompleted
        ? HabitDayState.completed
        : schedule.measure == HabitMeasure.check
        ? HabitDayState.incomplete
        : HabitDayState.unknown;
    return HabitDayProgress(state, schedule, entry, null);
  }

  HabitTotals totals(DateTime day, {LifeCategory? category}) {
    var eligible = 0;
    var complete = 0;
    var unknown = 0;
    for (final habit in habits) {
      final progress = on(habit, day);
      if (category != null && progress.schedule.category != category) continue;
      final state = progress.state;
      if (state.eligible) eligible++;
      if (state == HabitDayState.completed) complete++;
      if (state == HabitDayState.unknown) unknown++;
    }
    return HabitTotals(eligible, complete, unknown);
  }

  ({int current, int best}) streaks(Habit habit, DateTime reference) {
    var start = AppDateUtils.dateOnly(habit.createdAt);
    for (final schedule in habit.schedules) {
      final day = AppDateUtils.parseDay(schedule.startDay);
      if (day != null && day.isBefore(start)) start = day;
    }
    for (final entry in _entries.values) {
      if (entry.habitId == habit.id && entry.date.isBefore(start)) {
        start = AppDateUtils.dateOnly(entry.date);
      }
    }
    final end = AppDateUtils.dateOnly(reference);
    var current = 0;
    var best = 0;
    for (
      var day = start;
      !day.isAfter(end);
      day = AppDateUtils.addDays(day, 1)
    ) {
      final state = on(habit, day).state;
      if (state == HabitDayState.completed) {
        current++;
        if (current > best) best = current;
      } else if (state.eligible &&
          !(AppDateUtils.isSameDay(day, end) &&
              state == HabitDayState.unknown)) {
        current = 0;
      }
    }
    return (current: current, best: best);
  }
}
