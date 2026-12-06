import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/choice_filter_row.dart';
import '../../../../core/widgets/mood_selector.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../mood/presentation/widgets/mood_checkin_sheet.dart';
import '../../../mood/providers/mood_provider.dart';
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
  final _checkIn = GlobalKey();
  final _activities = GlobalKey();
  String _selectedCategory = 'Activity';

  void _selectCategory(String category) {
    setState(() => _selectedCategory = category);
    switch (category) {
      case 'Journal':
        context.go('/journal');
      case 'Sleep':
        context.push('/sleep');
      case 'Activity':
      case 'Mood':
        final target = category == 'Mood'
            ? _checkIn.currentContext
            : _activities.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(
            target,
            duration: AppDimensions.transition(context),
            curve: Curves.easeOut,
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(
      settingsProvider.select((settings) => settings.userName),
    );
    final moods = ref.watch(moodListProvider);
    final latestMood = ref.watch(todayLatestMoodProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: AppDimensions.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GreetingSection(userName: name),
              const SizedBox(height: AppDimensions.md),
              ChoiceFilterRow(
                values: const ['Activity', 'Mood', 'Journal', 'Sleep'],
                selected: _selectedCategory,
                labelFor: (value) => value,
                onSelected: _selectCategory,
              ),
              const SizedBox(height: AppDimensions.lg),
              const DailyAffirmationCard(),
              const SizedBox(height: AppDimensions.xxl),
              AppCard(
                key: _checkIn,
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.md,
                  AppDimensions.xs,
                  AppDimensions.md,
                  AppDimensions.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      onSelected: (mood) async {
                        try {
                          await ref
                              .read(moodListProvider.notifier)
                              .addMood(mood: mood);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not save your check-in. Try again.',
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xxl),
              SectionHeader(
                title: 'Quick actions',
                actionLabel: 'Open Calm',
                showArrowIcon: true,
                onAction: () => context.go('/exercises'),
              ),
              const QuickActionsGrid(),
              const SizedBox(height: AppDimensions.xxl),
              TodayOverviewGrid(key: _activities),
              const SizedBox(height: AppDimensions.xxl),
              SectionHeader(
                title: 'Weekly mood summary',
                actionLabel: 'See history',
                onAction: () => context.push('/mood/history'),
              ),
              WeeklyMoodChart(entries: moods),
            ],
          ),
        ),
      ),
    );
  }
}
