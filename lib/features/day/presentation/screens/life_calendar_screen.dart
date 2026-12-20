import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../life_finance/data/finance_models.dart';
import '../../../life_finance/providers/finance_provider.dart';
import '../../../mood/presentation/widgets/mood_checkin_sheet.dart';
import '../../../productivity/providers/productivity_provider.dart';
import '../../../wellness/providers/wellness_provider.dart';
import '../../data/life_day.dart';
import '../../providers/day_tracking_provider.dart';
import '../../providers/life_day_provider.dart';
import '../widgets/day_actions.dart';
import '../widgets/priority_list.dart';

enum _CalendarView { month, week, day }

class LifeCalendarScreen extends ConsumerStatefulWidget {
  const LifeCalendarScreen({super.key, this.day});

  final DateTime? day;

  @override
  ConsumerState<LifeCalendarScreen> createState() => _LifeCalendarScreenState();
}

class _LifeCalendarScreenState extends ConsumerState<LifeCalendarScreen> {
  late DateTime _date = widget.day ?? AppDateUtils.dateOnly(DateTime.now());
  _CalendarView _view = _CalendarView.month;

  DateTime get _today => AppDateUtils.dateOnly(DateTime.now());
  DateTime get _monthStart => DateTime(_date.year, _date.month);
  DateTime get _weekStart => AppDateUtils.addDays(_date, 1 - _date.weekday);

  DateTime _adjacent(int direction) => switch (_view) {
    _CalendarView.month => DateTime(_date.year, _date.month + direction),
    _CalendarView.week => AppDateUtils.addDays(_weekStart, direction * 7),
    _CalendarView.day => AppDateUtils.addDays(_date, direction),
  };

  @override
  Widget build(BuildContext context) {
    final start = _view == _CalendarView.month
        ? AppDateUtils.addDays(_monthStart, 1 - _monthStart.weekday)
        : _weekStart;
    final monthEnd = DateTime(_date.year, _date.month + 1, 0);
    final weekRows = (_monthStart.weekday - 1 + monthEnd.day + 6) ~/ 7;
    final rows = _view == _CalendarView.month ? weekRows : 1;
    final key = AppDateUtils.dayKey(_date);
    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Life Calendar'),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          Wrap(
            spacing: AppDimensions.sm,
            children: [
              for (final view in _CalendarView.values)
                ChoiceChip(
                  label: Text(switch (view) {
                    _CalendarView.month => 'Month',
                    _CalendarView.week => 'Week',
                    _CalendarView.day => 'Day',
                  }),
                  selected: view == _view,
                  onSelected: (_) => setState(() => _view = view),
                ),
            ],
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous period',
                onPressed: () => setState(() => _date = _adjacent(-1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _view == _CalendarView.month
                      ? DateFormat.yMMMM().format(_date)
                      : AppDateUtils.formatShortDate(_date),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Next period',
                onPressed: _adjacent(1).isAfter(_today)
                    ? null
                    : () => setState(() => _date = _adjacent(1)),
                icon: const Icon(Icons.chevron_right),
              ),
              IconButton(
                tooltip: 'Go to date',
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(1900),
                    lastDate: _today,
                  );
                  if (mounted && picked != null) setState(() => _date = picked);
                },
              ),
            ],
          ),
          if (_view != _CalendarView.day) ...[
            Row(
              children: [
                for (var weekday = 1; weekday <= 7; weekday++)
                  Expanded(
                    child: Text(
                      DateFormat.E().format(DateTime(2024, 1, weekday)),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
              ],
            ),
            for (var row = 0; row < rows; row++)
              Row(
                children: [
                  for (var column = 0; column < 7; column++)
                    Expanded(
                      child: _CalendarCell(
                        date: AppDateUtils.addDays(start, row * 7 + column),
                        selected: _date,
                        today: _today,
                        onSelected: (date) => setState(() => _date = date),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: AppDimensions.sm),
            const Text('Face shows mood · Checkmark shows habit completion'),
          ],
          const SizedBox(height: AppDimensions.lg),
          _CalendarDetails(date: _date, dayKey: key),
        ],
      ),
    );
  }
}

class _CalendarCell extends ConsumerWidget {
  const _CalendarCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  final DateTime date;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = AppDateUtils.dayKey(date);
    final color = context.mindspaceColors;
    final active = AppDateUtils.isSameDay(date, selected);
    final enabled = !date.isAfter(today);
    final mood = enabled
        ? ref.watch(dayRecordsProvider(key)).moods.firstOrNull
        : null;
    final totals = enabled
        ? ref.watch(habitProgressProvider).totals(date)
        : null;
    return Semantics(
      selected: active,
      label: [
        AppDateUtils.formatFullDate(date),
        if (mood != null) mood.mood.label,
        if (totals != null && totals.eligible > 0)
          '${totals.completed} of ${totals.eligible} habits complete',
      ].join(', '),
      child: Material(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        color: active ? color.primarySoft : Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => onSelected(date) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppDimensions.huge),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: enabled ? color.textPrimary : color.textSecondary,
                  ),
                ),
                Wrap(
                  children: [
                    if (mood != null)
                      Icon(Icons.mood, size: 12, color: color.accentBlue),
                    if (totals != null && totals.completed > 0)
                      Icon(
                        totals.completed == totals.eligible
                            ? Icons.check_circle_outline
                            : Icons.check,
                        size: 12,
                        color: color.success,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarDetails extends ConsumerWidget {
  const _CalendarDetails({required this.date, required this.dayKey});

  final DateTime date;
  final String dayKey;

  Future<void> _event(
    BuildContext context,
    WidgetRef ref, {
    String? id,
    String? label,
  }) async {
    final input = await askTrackingValue(
      context,
      label: id == null ? 'Add life event' : 'Edit life event',
      initial: label ?? '',
      clear: id != null,
      validate: (text) => text.isEmpty || text.length > 240
          ? 'Enter an event up to 240 characters.'
          : null,
    );
    if (input == null || !context.mounted) return;
    final eventId = id ?? const Uuid().v4();
    await saveTrackingChange(
      context,
      () => editLifeDay(ref, dayKey, (day) {
        final events = {...day.events};
        if (input.isEmpty) {
          events.remove(eventId);
        } else {
          events[eventId] = input;
        }
        return day.copyWith(events: events);
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(lifeDayProvider(dayKey));
    final records = ref.watch(dayRecordsProvider(dayKey));
    final totals = ref.watch(habitProgressProvider).totals(date);
    final nutrition = ref.watch(nutritionTotalsForDayProvider(dayKey));
    final workouts = ref
        .watch(workoutsProvider)
        .where((w) => w.dayKey == dayKey)
        .toList();
    final measurements = ref
        .watch(bodyMeasurementsProvider)
        .where((m) => m.dayKey == dayKey)
        .toList();
    final sessions = ref.watch(wellnessSessionsForDayProvider(dayKey));
    final focusSessions = ref
        .watch(focusSessionsProvider)
        .where((s) => s.dayKey == dayKey)
        .toList();
    final usage = ref.watch(usageForDayProvider(dayKey));
    final learning = ref
        .watch(learningEntriesProvider)
        .where((l) => l.dayKey == dayKey)
        .toList();
    final financeByCurrency = CurrencySummary.groupByCurrency(
      ref.watch(transactionsProvider).where((tx) => tx.dayKey == dayKey),
    );
    final relationships = ref
        .watch(relationshipActivitiesProvider)
        .where((r) => r.dayKey == dayKey)
        .toList();
    final memories = ref
        .watch(memoriesProvider)
        .where((m) => m.dayKey == dayKey)
        .toList();
    final achievements = ref
        .watch(achievementsProvider)
        .where((a) => a.dayKey == dayKey)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: AppDateUtils.formatFullDate(date)),
        Wrap(
          spacing: AppDimensions.sm,
          children: [
            ActionChip(
              label: const Text('Mood'),
              onPressed: () => MoodCheckinSheet.show(context, day: date),
            ),
            ActionChip(
              label: const Text('Sleep'),
              onPressed: () => context.push('/sleep?day=$dayKey'),
            ),
            ActionChip(
              label: const Text('Water'),
              onPressed: () => logWater(context, ref, dayKey),
            ),
            ActionChip(
              label: const Text('Journal'),
              onPressed: () => context.push('/journal/daily/new?day=$dayKey'),
            ),
            ActionChip(
              label: const Text('Thought'),
              onPressed: () => context.push('/journal/quick?day=$dayKey'),
            ),
            ActionChip(
              label: const Text('Life event'),
              onPressed: () => _event(context, ref),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        AppCard(
          child: Column(
            children: [
              ListTile(
                title: const Text('Habits'),
                subtitle: Text(
                  totals.eligible == 0
                      ? 'None scheduled'
                      : '${totals.completed} of ${totals.eligible} completed',
                ),
                onTap: () => context.push('/habits?day=$dayKey'),
              ),
              for (final period in CheckInPeriod.values)
                ListTile(
                  title: Text(period.label),
                  subtitle: Text(
                    day.checkIn(period).completed
                        ? 'Complete'
                        : day.checkIn(period).started
                        ? 'Draft'
                        : 'Not started',
                  ),
                  onTap: () =>
                      context.push('/check-in/${period.name}?day=$dayKey'),
                ),
              for (final event in day.events.entries)
                ListTile(
                  title: Text(event.value),
                  leading: const Icon(Icons.event_outlined),
                  onTap: () =>
                      _event(context, ref, id: event.key, label: event.value),
                ),
              if (day.checkIn(CheckInPeriod.evening).answers['achievements']
                  case final achievements?)
                ListTile(
                  title: const Text('Achievements'),
                  subtitle: Text(achievements),
                  onTap: () => context.push('/check-in/evening?day=$dayKey'),
                ),
              for (final entry in records.moods)
                ListTile(
                  title: Text(entry.mood.label),
                  subtitle: Text(
                    entry.note ?? AppDateUtils.formatTime(entry.createdAt),
                  ),
                  onTap: () => MoodCheckinSheet.show(context, entry: entry),
                ),
              for (final entry in records.sleep)
                ListTile(
                  title: Text('Sleep · ${entry.duration} h'),
                  subtitle: Text('Quality ${entry.quality}/5'),
                  onTap: () =>
                      context.push('/sleep?day=$dayKey&id=${entry.id}'),
                ),
              for (final entry in records.journals)
                ListTile(
                  title: Text(
                    entry.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  leading: const Icon(Icons.menu_book_outlined),
                  onTap: () => context.push('/journal/daily/${entry.id}'),
                ),
              for (final entry in records.thoughts)
                ListTile(
                  title: Text(entry.title),
                  leading: const Icon(Icons.psychology_outlined),
                  onTap: () => context.push('/journal/thought/${entry.id}'),
                ),
              for (final entry in day.water)
                ListTile(
                  title: Text('Water · ${entry.millilitres} mL'),
                  onTap: () => logWater(context, ref, dayKey, existing: entry),
                ),
              for (final metric in DayMetric.values)
                ListTile(
                  title: Text(metric.label),
                  subtitle: day.metrics[metric] == null
                      ? null
                      : Text('${day.metrics[metric]} ${metric.unit}'),
                  onTap: () => logDayMetric(context, ref, dayKey, metric),
                ),
              if (nutrition.totalCount > 0)
                ListTile(
                  leading: const Icon(Icons.restaurant_menu_outlined),
                  title: Text('Nutrition · ${nutrition.totalCalories} kcal'),
                  subtitle: Text(
                    'Verified ${nutrition.verifiedCalories} · '
                    'Estimated ${nutrition.estimatedCalories} kcal',
                  ),
                  onTap: () => context.push('/track/nutrition?day=$dayKey'),
                ),
              for (final workout in workouts)
                ListTile(
                  leading: const Icon(Icons.fitness_center_outlined),
                  title: Text('Workout · ${workout.title}'),
                  subtitle: Text('${workout.durationMin} min'),
                  onTap: () => context.push('/track/workouts?day=$dayKey'),
                ),
              for (final m in measurements)
                ListTile(
                  leading: const Icon(Icons.straighten_outlined),
                  title: const Text('Body measurement'),
                  subtitle: Text(
                    m.weightKg != null
                        ? '${m.weightKg!.toStringAsFixed(1)} kg'
                        : 'Logged',
                  ),
                  onTap: () => context.push('/track/body?day=$dayKey'),
                ),
              for (final s in sessions)
                ListTile(
                  leading: const Icon(Icons.self_improvement_outlined),
                  title: Text(s.title),
                  subtitle: Text(
                    '${s.type.label} · ${(s.durationSeconds / 60).round()} min',
                  ),
                  onTap: () => context.push('/track/sessions?day=$dayKey'),
                ),
              for (final f in focusSessions)
                ListTile(
                  leading: const Icon(Icons.center_focus_strong_outlined),
                  title: Text(f.label),
                  subtitle: Text(
                    '${f.kind.label} · ${(f.durationSeconds / 60).round()} min',
                  ),
                  onTap: () => context.push('/track/focus-timer'),
                ),
              if (usage.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.devices_outlined),
                  title: Text(
                    'Digital usage · ${usage.fold<int>(0, (sum, u) => sum + u.minutes)} min',
                  ),
                  onTap: () => context.push('/track/digital-usage?day=$dayKey'),
                ),
              for (final l in learning)
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text('Learning · ${l.topic}'),
                  subtitle: Text('${l.minutes} min'),
                  onTap: () => context.push('/track/growth?tab=2'),
                ),
              for (final summary in financeByCurrency.values)
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: Text('Finance (${summary.currencyCode})'),
                  subtitle: Text(
                    'Net ${formatMoney(summary.netMinor, summary.currencyCode)}',
                  ),
                  onTap: () => context.push('/track/finance?tab=0'),
                ),
              for (final rel in relationships)
                ListTile(
                  leading: const Icon(Icons.people_outline_rounded),
                  title: Text(rel.personOrGroup),
                  subtitle: Text(rel.activity),
                  onTap: () => context.push('/track/personal-life?tab=0'),
                ),
              for (final mem in memories)
                ListTile(
                  leading: const Icon(Icons.photo_album_outlined),
                  title: Text('Memory · ${mem.title}'),
                  onTap: () => context.push('/track/personal-life?tab=1'),
                ),
              for (final ach in achievements)
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: Text('Achievement · ${ach.title}'),
                  onTap: () => context.push('/track/personal-life?tab=2'),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.md),
        PriorityList(day: dayKey),
      ],
    );
  }
}
