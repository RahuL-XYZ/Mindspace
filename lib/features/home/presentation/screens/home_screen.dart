import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/mood_selector.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/data/life_day.dart';
import '../../../day/presentation/widgets/day_actions.dart';
import '../../../day/presentation/widgets/priority_list.dart';
import '../../../day/providers/day_preferences_provider.dart';
import '../../../day/providers/day_tracking_provider.dart';
import '../../../day/providers/life_day_provider.dart';
import '../../../mood/data/models/mood_entry.dart';
import '../../../mood/presentation/widgets/mood_checkin_sheet.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../profile/providers/settings_provider.dart';
import '../widgets/greeting_section.dart';
import '../widgets/today_metrics.dart';
import '../widgets/today_routines.dart';

enum _DateOption { calendar, pick, today, routines, moodHistory }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime? _selectedDay;
  bool _loggingMood = false;
  Timer? _clock;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshClock);
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    final now = DateTime.now();
    final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);
    _clock = Timer(nextHour.difference(now), _refreshClock);
  }

  void _refreshClock() {
    _clock?.cancel();
    _scheduleRefresh();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _clock?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _logMood(MoodLevel mood, DateTime day) async {
    if (_loggingMood) return;
    _loggingMood = true;
    try {
      final saved = await saveTrackingChange(context, () async {
        await ref
            .read(moodListProvider.notifier)
            .addMood(mood: mood, createdAt: AppDateUtils.entryTime(day));
      });
      if (saved && mounted) unawaited(HapticFeedback.selectionClick());
    } finally {
      _loggingMood = false;
    }
  }

  Future<void> _openDateOptions(DateTime date, DateTime today) async {
    final option = await showModalBottomSheet<_DateOption>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: AppDimensions.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(title: 'Your day'),
              ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Life Calendar'),
                onTap: () => Navigator.pop(context, _DateOption.calendar),
              ),
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text('Choose date'),
                onTap: () => Navigator.pop(context, _DateOption.pick),
              ),
              if (!AppDateUtils.isSameDay(date, today))
                ListTile(
                  leading: const Icon(Icons.today_outlined),
                  title: const Text('Return to today'),
                  onTap: () => Navigator.pop(context, _DateOption.today),
                ),
              ListTile(
                leading: const Icon(Icons.checklist_outlined),
                title: const Text('Daily routines'),
                onTap: () => Navigator.pop(context, _DateOption.routines),
              ),
              ListTile(
                leading: const Icon(Icons.mood_outlined),
                title: const Text('Mood history'),
                onTap: () => Navigator.pop(context, _DateOption.moodHistory),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (option) {
      case _DateOption.calendar:
        context.push('/calendar?day=${AppDateUtils.dayKey(date)}');
      case _DateOption.pick:
        final selected = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(1900),
          lastDate: today,
        );
        if (selected != null && mounted) {
          setState(
            () => _selectedDay = AppDateUtils.isSameDay(selected, today)
                ? null
                : selected,
          );
        }
      case _DateOption.today:
        setState(() => _selectedDay = null);
      case _DateOption.routines:
        await TodayRoutines.show(context, date);
      case _DateOption.moodHistory:
        context.push('/mood/history');
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = AppDateUtils.dateOnly(now);
    final date = _selectedDay ?? today;
    final day = AppDateUtils.dayKey(date);
    final isToday = AppDateUtils.isSameDay(date, today);
    final name = ref.watch(
      settingsProvider.select((settings) => settings.userName),
    );
    final preferences = ref.watch(dayPreferencesProvider);
    final daily = ref.watch(lifeDayProvider(day));
    final mood = ref.watch(dayRecordsProvider(day)).moods.firstOrNull?.mood;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppDimensions.narrowContentWidth,
            ),
            child: ListView(
              padding: AppDimensions.pagePadding,
              children: [
                GreetingSection(
                  userName: name,
                  now: now,
                  date: date,
                  onDateOptions: () => _openDateOptions(date, today),
                ),
                const SizedBox(height: AppDimensions.xxl),
                _DailyProgress(date: date, daily: daily),
                for (final section in preferences.sections)
                  if (!preferences.hidden.contains(section.name) &&
                      (isToday || section != TodaySection.suggestions)) ...[
                    const SizedBox(height: AppDimensions.xxl),
                    switch (section) {
                      TodaySection.mood => _MoodCheckIn(
                        mood: mood,
                        date: date,
                        onSelected: (mood) => _logMood(mood, date),
                      ),
                      TodaySection.priorities => PriorityList(
                        day: day,
                        title: isToday ? 'Today’s priorities' : 'Priorities',
                        compact: true,
                      ),
                      TodaySection.activity => TodayMetrics(
                        day: day,
                        metrics: preferences.metrics,
                      ),
                      TodaySection.suggestions => _WellnessAction(
                        now: now,
                        daily: daily,
                      ),
                    },
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyProgress extends ConsumerWidget {
  const _DailyProgress({required this.date, required this.daily});

  final DateTime date;
  final LifeDay daily;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitProgressProvider).totals(date);
    final day = AppDateUtils.dayKey(date);
    final usingPriorities = habits.eligible == 0 && daily.priorities.isNotEmpty;
    final total = usingPriorities ? daily.priorities.length : habits.eligible;
    final completed = usingPriorities
        ? daily.completedPriorities
        : habits.completed;
    final unit = usingPriorities
        ? (total == 1 ? 'priority' : 'priorities')
        : (total == 1 ? 'habit' : 'habits');
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;

    return AppCard(
      variant: AppCardVariant.accent,
      radius: AppDimensions.radiusPill,
      padding: const EdgeInsets.all(AppDimensions.xl),
      onTap: usingPriorities ? null : () => context.push('/habits?day=$day'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Daily progress', style: text.titleMedium)),
              if (!usingPriorities)
                Icon(
                  Icons.arrow_outward,
                  color: colors.primary,
                  size: AppDimensions.iconMd,
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          if (total == 0)
            Text(
              'No habits scheduled. View habits to get started.',
              style: text.bodySmall,
            )
          else ...[
            Semantics(
              container: true,
              label: '$completed of $total $unit complete',
              child: ExcludeSemantics(
                child: Wrap(
                  spacing: AppDimensions.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('$completed / $total', style: text.headlineLarge),
                    Text('$unit complete', style: text.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            ExcludeSemantics(
              child: LinearProgressIndicator(value: completed / total),
            ),
          ],
        ],
      ),
    );
  }
}

class _MoodCheckIn extends StatelessWidget {
  const _MoodCheckIn({
    required this.mood,
    required this.date,
    required this.onSelected,
  });

  final MoodLevel? mood;
  final DateTime date;
  final ValueChanged<MoodLevel> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'How are you feeling?',
          actionLabel: 'Add details',
          onAction: () =>
              MoodCheckinSheet.show(context, initialMood: mood, day: date),
        ),
        MoodSelector(
          selectedMood: mood,
          onSelected: onSelected,
          monochrome: true,
        ),
      ],
    );
  }
}

class _WellnessAction extends StatelessWidget {
  const _WellnessAction({required this.now, required this.daily});

  final DateTime now;
  final LifeDay daily;

  @override
  Widget build(BuildContext context) {
    final day = AppDateUtils.dayKey(now);
    final draft = CheckInPeriod.values.reversed.where((period) {
      final checkIn = daily.checkIn(period);
      return checkIn.started && !checkIn.completed;
    }).firstOrNull;
    final (title, description, icon, path) = switch (draft) {
      final period? => (
        'Continue your check-in',
        'Pick up your ${period.name} reflection.',
        Icons.edit_note_outlined,
        '/check-in/${period.name}?day=$day',
      ),
      _ when (daily.metrics[DayMetric.focus] ?? 0) >= 90 => (
        'Take a mindful pause',
        'Take a short break after your focus time.',
        Icons.spa_outlined,
        '/exercises/pause',
      ),
      _ => (
        'Take a breathing break',
        'Follow a guided breathing exercise.',
        Icons.air_outlined,
        '/exercises/breathing',
      ),
    };
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'A moment for you'),
        AppCard(
          color: colors.secondarySoft,
          onTap: () => context.push(path),
          child: Row(
            children: [
              Icon(icon, color: colors.accentOchre),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall),
                    const SizedBox(height: AppDimensions.xs),
                    Text(description, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Icon(
                Icons.chevron_right,
                color: colors.accentOchre,
                size: AppDimensions.iconSm,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
