import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/stats_card.dart';
import '../../../habits/data/models/sleep_entry.dart';
import '../../../mood/data/models/mood_entry.dart';

/// Today's overview card with a 7-day calendar strip (matching reference Screen 3)
/// and 2x2 inner metric cards.
class TodayOverviewGrid extends StatelessWidget {
  const TodayOverviewGrid({
    super.key,
    required this.latestMood,
    required this.thoughtsToday,
    required this.totalJournalsToday,
    required this.moodCountToday,
    this.latestSleep,
    this.habitsDoneToday = 0,
    this.totalActiveHabits = 0,
  });

  final MoodEntry? latestMood;
  final int thoughtsToday;
  final int totalJournalsToday;
  final int moodCountToday;
  final SleepEntry? latestSleep;
  final int habitsDoneToday;
  final int totalActiveHabits;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final theme = Theme.of(context);
    final now = DateTime.now();
    // Center a 7-day strip around today
    final startOfWeek = now.subtract(Duration(days: now.weekday % 7));
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final day = startOfWeek.add(Duration(days: index));
              final isToday = day.day == now.day &&
                  day.month == now.month &&
                  day.year == now.year;
              return Container(
                width: 40,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: isToday
                    ? BoxDecoration(
                        color: colors.primary,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusPill),
                      )
                    : null,
                child: Column(
                  children: [
                    Text(
                      dayLetters[index],
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isToday
                            ? AppColors.textPrimaryLight
                            : colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${day.day}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: isToday
                            ? AppColors.textPrimaryLight
                            : colors.textPrimary,
                        fontWeight:
                            isToday ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: AppDimensions.lg),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  isInner: true,
                  label: 'Current Mood',
                  value: latestMood != null
                      ? '${latestMood!.mood.label} (${latestMood!.intensity}/10)'
                      : 'Not logged',
                  icon: Icons.mood_rounded,
                  accentColor: latestMood?.mood.color ?? colors.primary,
                  onTap: () => context.push('/mood/history'),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: StatsCard(
                  isInner: true,
                  label: 'Thoughts Today',
                  value: '$thoughtsToday',
                  icon: Icons.psychology_outlined,
                  accentColor: colors.accentCoral,
                  onTap: () => context.go('/journal'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          Row(
            children: [
              Expanded(
                child: StatsCard(
                  isInner: true,
                  label: 'Sleep',
                  value: latestSleep != null
                      ? '${latestSleep!.duration.toStringAsFixed(1)}h'
                      : 'Log sleep',
                  icon: Icons.bedtime_outlined,
                  accentColor: colors.accentBlue,
                  onTap: () => context.push('/sleep'),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: StatsCard(
                  isInner: true,
                  label: 'Habits',
                  value: '$habitsDoneToday/$totalActiveHabits',
                  icon: Icons.check_circle_outline_rounded,
                  accentColor: colors.secondary,
                  onTap: () => context.push('/habits'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
