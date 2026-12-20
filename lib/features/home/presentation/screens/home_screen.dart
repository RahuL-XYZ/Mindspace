import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/mood_selector.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/data/life_category.dart';
import '../../../day/data/life_day.dart';
import '../../../day/presentation/widgets/day_actions.dart';
import '../../../day/presentation/widgets/priority_list.dart';
import '../../../day/providers/day_preferences_provider.dart';
import '../../../day/providers/day_tracking_provider.dart';
import '../../../day/providers/life_day_provider.dart';
import '../../../habits/data/habit_progress.dart';
import '../../../mood/presentation/widgets/mood_checkin_sheet.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../profile/providers/notification_settings_provider.dart';
import '../../../profile/providers/settings_provider.dart';
import '../widgets/daily_affirmation_card.dart';
import '../widgets/greeting_section.dart';
import '../widgets/quick_actions_grid.dart';
import '../widgets/today_overview_grid.dart';
import '../widgets/weekly_mood_chart.dart';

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
    final remaining = nextHour.difference(now);
    _clock = Timer(
      remaining.isNegative ? const Duration(minutes: 1) : remaining,
      _refreshClock,
    );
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

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = AppDateUtils.dateOnly(now);
    final day = _selectedDay ?? today;
    final key = AppDateUtils.dayKey(day);
    final isToday = AppDateUtils.isSameDay(day, today);
    final name = ref.watch(
      settingsProvider.select((settings) => settings.userName),
    );
    final preferences = ref.watch(dayPreferencesProvider);
    final latestMood = ref.watch(dayRecordsProvider(key)).moods.firstOrNull;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: AppDimensions.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GreetingSection(userName: name),
              const SizedBox(height: AppDimensions.lg),
              SectionHeader(
                title: isToday
                    ? 'Today’s activities'
                    : AppDateUtils.formatFullDate(day),
                actionLabel: 'Choose date',
                onAction: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: day,
                    firstDate: DateTime(1900),
                    lastDate: today,
                  );
                  if (date != null && mounted)
                    setState(() => _selectedDay = date);
                },
              ),
              WeekStrip(
                selected: day,
                today: today,
                onDateSelected: (date) => setState(() => _selectedDay = date),
              ),
              Wrap(
                spacing: AppDimensions.sm,
                children: [
                  ActionChip(
                    label: const Text('Life Calendar'),
                    onPressed: () => context.push('/calendar?day=$key'),
                  ),
                  ActionChip(
                    label: const Text('Calm'),
                    onPressed: () => context.push('/exercises'),
                  ),
                  ActionChip(
                    label: const Text('Customize'),
                    onPressed: () => context.push('/profile/daily'),
                  ),
                  if (!isToday)
                    ActionChip(
                      label: const Text('Today'),
                      onPressed: () => setState(() => _selectedDay = null),
                    ),
                ],
              ),
              for (final section in preferences.sections)
                if (!preferences.hidden.contains(section.name) &&
                    (section != TodaySection.suggestions ||
                        (ref
                                    .watch(lifeDayProvider(key))
                                    .metrics[DayMetric.focus] ??
                                0) >=
                            90)) ...[
                  const SizedBox(height: AppDimensions.lg),
                  switch (section) {
                    TodaySection.mood => AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: 'How are you feeling?',
                            actionLabel: 'Add details',
                            onAction: () => MoodCheckinSheet.show(
                              context,
                              initialMood: latestMood?.mood,
                              day: day,
                            ),
                          ),
                          MoodSelector(
                            selectedMood: latestMood?.mood,
                            onSelected: (mood) async {
                              if (_loggingMood) return;
                              _loggingMood = true;
                              try {
                                await saveTrackingChange(context, () async {
                                  await ref
                                      .read(moodListProvider.notifier)
                                      .addMood(
                                        mood: mood,
                                        createdAt: AppDateUtils.entryTime(day),
                                      );
                                });
                              } finally {
                                _loggingMood = false;
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    TodaySection.activity => TodayOverviewGrid(date: day),
                    TodaySection.routines => _TodayRoutines(date: day),
                    TodaySection.priorities => PriorityList(day: key),
                    TodaySection.categories => _TodayCategories(date: day),
                    TodaySection.quickActions => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionHeader(title: 'Quick actions'),
                        QuickActionsGrid(day: key),
                      ],
                    ),
                    TodaySection.affirmation => const DailyAffirmationCard(),
                    TodaySection.suggestions => AppCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Take a mindful pause'),
                        subtitle: const Text(
                          'You logged at least 90 minutes of focus on this day.',
                        ),
                        leading: const Icon(Icons.spa_outlined),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/exercises/pause'),
                      ),
                    ),
                    TodaySection.moodTrend => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionHeader(
                          title: 'Weekly mood summary',
                          actionLabel: 'See history',
                          onAction: () => context.push('/mood/history'),
                        ),
                        WeeklyMoodChart(
                          entries: ref.watch(moodListProvider),
                          end: day,
                        ),
                      ],
                    ),
                  },
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayRoutines extends ConsumerWidget {
  const _TodayRoutines({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = AppDateUtils.dayKey(date);
    final daily = ref.watch(lifeDayProvider(key));
    final morning = daily.checkIn(CheckInPeriod.morning);
    final evening = daily.checkIn(CheckInPeriod.evening);
    final upcoming = _upcoming(
      ref.watch(notificationSettingsProvider),
      ref.read(notificationServiceProvider),
      DateTime.now(),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Daily routines'),
          if (morning.answers['intention'] case final intention?)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Intention'),
              subtitle: Text(intention),
            ),
          for (final period in CheckInPeriod.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                daily.checkIn(period).completed
                    ? Icons.check_circle_outline
                    : Icons.circle_outlined,
              ),
              title: Text(period.label),
              subtitle: Text(
                daily.checkIn(period).completed
                    ? 'Complete'
                    : daily.checkIn(period).started
                    ? 'Continue draft'
                    : 'Optional',
              ),
              onTap: () => context.push('/check-in/${period.name}?day=$key'),
            ),
          if (evening.answers['lessons'] case final reflection?)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Daily reflection'),
              subtitle: Text(reflection),
            ),
          if (upcoming != null && AppDateUtils.isSameDay(date, DateTime.now()))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_none),
              title: Text(upcoming.preference.title),
              subtitle: Text(
                '${AppDateUtils.formatShortDate(upcoming.time)} · ${AppDateUtils.formatTime(upcoming.time)}',
              ),
              onTap: () => context.push('/profile/notifications'),
            ),
        ],
      ),
    );
  }

  ({ReminderPreference preference, DateTime time})? _upcoming(
    List<ReminderPreference> preferences,
    NotificationService notifications,
    DateTime now,
  ) {
    ({ReminderPreference preference, DateTime time})? next;
    for (final preference in preferences) {
      final time = notifications.upcomingOccurrence(preference, now);
      if (time != null && (next == null || time.isBefore(next.time))) {
        next = (preference: preference, time: time);
      }
    }
    return next;
  }
}

class _TodayCategories extends ConsumerWidget {
  const _TodayCategories({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(habitProgressProvider);
    final key = AppDateUtils.dayKey(date);
    return AppCard(
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('Life categories'),
        children: [
          for (final category in LifeCategory.values)
            ListTile(
              leading: Icon(category.icon),
              title: Text(category.label),
              subtitle: Text(
                _summary(progress.totals(date, category: category)),
              ),
              onTap: () =>
                  context.push('/habits?day=$key&category=${category.name}'),
            ),
        ],
      ),
    );
  }

  String _summary(HabitTotals totals) => totals.eligible == 0
      ? 'No habits scheduled'
      : '${totals.completed} of ${totals.eligible} habits complete';
}
