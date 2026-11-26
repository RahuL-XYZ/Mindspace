import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/mood_selector.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../habits/providers/habits_provider.dart';
import '../../../habits/providers/sleep_provider.dart';
import '../../../journal/providers/journal_provider.dart';
import '../../../mood/data/models/mood_entry.dart';
import '../../../mood/presentation/widgets/mood_checkin_sheet.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../profile/providers/settings_provider.dart';
import '../../../thought_journal/providers/thought_provider.dart';
import '../widgets/daily_affirmation_card.dart';
import '../widgets/greeting_section.dart';
import '../widgets/quick_actions_grid.dart';
import '../widgets/today_overview_grid.dart';
import '../widgets/weekly_mood_chart.dart';

/// Personalized Mindspace Home dashboard closely matching the reference UI.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedCategory = 0;

  static const _categories = ['Activity', 'Mood', 'Journal', 'Sleep'];

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final moods = ref.watch(moodListProvider);
    final latestMood = ref.watch(todayLatestMoodProvider);
    final thoughtsToday = ref.watch(todayThoughtCountProvider);
    final journals = ref.watch(journalListProvider);
    final latestSleep = ref.watch(latestSleepEntryProvider);
    final habitsDoneToday = ref.watch(todayHabitsCompletedCountProvider);
    final totalActiveHabits =
        ref.watch(habitListProvider).where((h) => h.isActive).length;

    final now = DateTime.now();
    final moodCountToday =
        moods.where((m) => AppDateUtils.isSameDay(m.createdAt, now)).length;
    final journalsToday =
        journals.where((j) => AppDateUtils.isSameDay(j.createdAt, now)).length;

    final colors = context.mindspaceColors;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.xl,
            AppDimensions.md,
            AppDimensions.xl,
            110,
          ),
          children: [
            GreetingSection(userName: settings.userName),
            const SizedBox(height: AppDimensions.lg),

            // Category Filter Pills (Activity, Mood, Journal, Sleep)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppDimensions.sm),
                itemBuilder: (context, index) {
                  final selected = _selectedCategory == index;
                  return InkWell(
                    onTap: () {
                      setState(() => _selectedCategory = index);
                      if (index == 2) context.go('/journal');
                      if (index == 3) context.push('/sleep');
                    },
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusPill),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.lg,
                        vertical: AppDimensions.sm,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? colors.primary : colors.surface,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusPill),
                        border: Border.all(
                          color: selected ? colors.primary : colors.border,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _categories[index],
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.textPrimaryLight
                                : colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Mood Check-in Card (styled like Mood History in reference)
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: 'How are you feeling?',
                    actionLabel: 'Add details',
                    onAction: () => MoodCheckinSheet.show(
                      context,
                      initialMood: latestMood?.mood,
                    ),
                  ),
                  MoodSelector(
                    selectedMood: latestMood?.mood,
                    onSelected: (MoodLevel mood) async {
                      await ref
                          .read(moodListProvider.notifier)
                          .addMood(mood: mood);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Checked in as ${mood.label}'),
                            behavior: SnackBarBehavior.floating,
                            action: SnackBarAction(
                              label: 'History',
                              onPressed: () => context.push('/mood/history'),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            SectionHeader(
              title: 'Actions',
              showArrowIcon: true,
              onAction: () => context.go('/exercises'),
            ),
            const QuickActionsGrid(),
            const SizedBox(height: AppDimensions.xl),

            const SectionHeader(title: 'Today Your Activities'),
            TodayOverviewGrid(
              latestMood: latestMood,
              thoughtsToday: thoughtsToday,
              totalJournalsToday: journalsToday,
              moodCountToday: moodCountToday,
              latestSleep: latestSleep,
              habitsDoneToday: habitsDoneToday,
              totalActiveHabits: totalActiveHabits,
            ),
            const SizedBox(height: AppDimensions.xl),

            const SectionHeader(title: 'Activity Suggestions'),
            const DailyAffirmationCard(),
            const SizedBox(height: AppDimensions.xl),

            SectionHeader(
              title: 'Weekly Mood Summary',
              actionLabel: 'See history',
              onAction: () => context.push('/mood/history'),
            ),
            WeeklyMoodChart(entries: moods),
          ],
        ),
      ),
    );
  }
}
