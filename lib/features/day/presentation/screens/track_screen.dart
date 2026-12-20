import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../habits/data/habit_progress.dart';
import '../../data/life_category.dart';
import '../../data/life_day.dart';
import '../../providers/day_tracking_provider.dart';
import '../widgets/day_actions.dart';

class TrackScreen extends ConsumerWidget {
  const TrackScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = day ?? DateTime.now();
    final key = AppDateUtils.dayKey(date);
    final progress = ref.watch(habitProgressProvider);
    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Track', showBack: false),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          SectionHeader(
            title: 'Life categories',
            actionLabel: 'All habits',
            onAction: () => context.push('/habits?day=$key'),
          ),
          for (final category in LifeCategory.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDimensions.sm),
              child: AppCard(
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  leading: Icon(category.icon),
                  title: Text(category.label),
                  subtitle: _categoryStatus(
                    progress.totals(date, category: category),
                  ),
                  children: [
                    ListTile(
                      leading: const Icon(Icons.check_circle_outline),
                      title: const Text('Habits'),
                      onTap: () => context.push(
                        '/habits?day=$key&category=${category.name}',
                      ),
                    ),
                    if (category == LifeCategory.physical) ...[
                      ListTile(
                        title: const Text('Sleep'),
                        onTap: () => context.push('/sleep?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Hydration & water'),
                        onTap: () => context.push('/track/hydration?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Nutrition & saved meals'),
                        onTap: () => context.push('/track/nutrition?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Workouts & records'),
                        onTap: () => context.push('/track/workouts?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Body measurements'),
                        onTap: () => context.push('/track/body?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Physical activity'),
                        onTap: () =>
                            logDayMetric(context, ref, key, DayMetric.activity),
                      ),
                    ],
                    if (category == LifeCategory.mental) ...[
                      ListTile(
                        title: const Text('Calm Your Mind'),
                        onTap: () => context.push('/exercises'),
                      ),
                      ListTile(
                        title: const Text('Soundscapes'),
                        onTap: () => context.push('/soundscapes'),
                      ),
                      ListTile(
                        title: const Text('Meditation & sound history'),
                        onTap: () => context.push('/track/sessions?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Gratitude journal'),
                        onTap: () => context.push('/journal?tab=daily'),
                      ),
                      ListTile(
                        title: const Text('Mood history'),
                        onTap: () => context.push('/mood/history'),
                      ),
                    ],
                    if (category == LifeCategory.digital) ...[
                      ListTile(
                        title: const Text('Screen time'),
                        onTap: () => logDayMetric(
                          context,
                          ref,
                          key,
                          DayMetric.screenTime,
                        ),
                      ),
                      ListTile(
                        title: const Text('Digital usage log'),
                        onTap: () =>
                            context.push('/track/digital-usage?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Digital detox timer'),
                        onTap: () => context.push('/track/focus-timer'),
                      ),
                    ],
                    if (category == LifeCategory.productivity) ...[
                      ListTile(
                        title: const Text('Tasks & recurrence'),
                        onTap: () => context.push('/track/tasks?day=$key'),
                      ),
                      ListTile(
                        title: const Text('Focus timer'),
                        onTap: () => context.push('/track/focus-timer'),
                      ),
                      ListTile(
                        title: const Text('Focus time'),
                        onTap: () =>
                            logDayMetric(context, ref, key, DayMetric.focus),
                      ),
                      ListTile(
                        title: const Text('Goals & challenges'),
                        onTap: () => context.push('/track/growth?tab=0'),
                      ),
                    ],
                    if (category == LifeCategory.finance) ...[
                      ListTile(
                        title: const Text('Expenses & income'),
                        onTap: () => context.push('/track/finance?tab=0'),
                      ),
                      ListTile(
                        title: const Text('Budgets'),
                        onTap: () => context.push('/track/finance?tab=1'),
                      ),
                      ListTile(
                        title: const Text('Savings & emergency fund'),
                        onTap: () => context.push('/track/finance?tab=2'),
                      ),
                      ListTile(
                        title: const Text('Planned purchases'),
                        onTap: () => context.push('/track/finance?tab=3'),
                      ),
                    ],
                    if (category == LifeCategory.relationships) ...[
                      ListTile(
                        title: const Text('Relationships & activities'),
                        onTap: () => context.push('/track/personal-life?tab=0'),
                      ),
                      ListTile(
                        title: const Text('Memories'),
                        onTap: () => context.push('/track/personal-life?tab=1'),
                      ),
                      ListTile(
                        title: const Text('Personal achievements'),
                        onTap: () => context.push('/track/personal-life?tab=2'),
                      ),
                    ],
                    if (category == LifeCategory.development) ...[
                      ListTile(
                        title: const Text('Reading tracker'),
                        onTap: () => context.push('/track/growth?tab=1'),
                      ),
                      ListTile(
                        title: const Text('Learning logs'),
                        onTap: () => context.push('/track/growth?tab=2'),
                      ),
                      ListTile(
                        title: const Text('Challenges'),
                        onTap: () => context.push('/track/growth?tab=3'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget? _categoryStatus(HabitTotals totals) => totals.eligible == 0
    ? null
    : Text('${totals.completed} of ${totals.eligible} habits complete');
