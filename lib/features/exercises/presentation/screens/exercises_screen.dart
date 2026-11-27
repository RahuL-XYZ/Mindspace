import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../providers/exercises_provider.dart';

/// Calm Your Mind — Wellness Exercises hub styled after Screen 2
/// ("Meditation & Mindfulness") of the reference design.
class ExercisesScreen extends ConsumerStatefulWidget {
  const ExercisesScreen({super.key});

  @override
  ConsumerState<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends ConsumerState<ExercisesScreen> {
  String _query = '';
  int _categoryIndex = 0;

  static const _categories = ['All', 'Breathing', 'Grounding', 'Reframing'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final prompt = ref.watch(exercisesProvider).currentPrompt;

    final exercises = [
      _ExerciseItem(
        category: 'Breathing',
        icon: Icons.air_rounded,
        title: 'Guided Breathing',
        subtitle: 'Box breathing, 4-7-8, slow, or custom timer',
        duration: '4–10 min',
        badgeColor: colors.primary,
        isFeatured: true,
        route: '/exercises/breathing',
      ),
      _ExerciseItem(
        category: 'Grounding',
        icon: Icons.landscape_outlined,
        title: '5-4-3-2-1 Grounding',
        subtitle: 'Step-by-step sensory check-in to settle your mind',
        duration: '5 min',
        badgeColor: colors.accentBlue,
        route: '/exercises/grounding',
      ),
      _ExerciseItem(
        category: 'Reframing',
        icon: Icons.psychology_alt_outlined,
        title: 'Thought Reframing',
        subtitle: '6-step guided wizard to build a balanced thought',
        duration: '6 steps',
        badgeColor: colors.accentCoral,
        route: '/exercises/reframe',
      ),
      _ExerciseItem(
        category: 'Breathing',
        icon: Icons.timer_outlined,
        title: 'Mindful Pause',
        subtitle: 'Simple 1, 3, 5, or 10 minute quiet timer',
        duration: '1–10 min',
        badgeColor: colors.secondary,
        route: '/exercises/pause',
      ),
    ].where((item) {
      final matchesCat = _categoryIndex == 0 ||
          item.category == _categories[_categoryIndex];
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.subtitle.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();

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
            Text(
              'Calm Your Mind',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            AppSearchBar(
              hintText: 'Search breathing, grounding, pause...',
              onChanged: (v) => setState(() => _query = v),
              hasFilterActive: _query.isNotEmpty,
              onClear: () => setState(() => _query = ''),
            ),
            const SizedBox(height: AppDimensions.md),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppDimensions.sm),
                itemBuilder: (context, index) {
                  final selected = _categoryIndex == index;
                  return InkWell(
                    onTap: () => setState(() => _categoryIndex = index),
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
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primarySoft,
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusPill),
                        ),
                        child: Text(
                          'Reflection Prompt',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            ref.read(exercisesProvider.notifier).nextPrompt(),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Another'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: Text(
                      prompt,
                      key: ValueKey(prompt),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  FilledButton.icon(
                    onPressed: () => context.push(
                      '/journal/daily/new?prompt=${Uri.encodeComponent(prompt)}',
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Journal This Prompt'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            const SectionHeader(title: 'Mindfulness & Exercises'),
            ...exercises.map(
              (ex) => Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.md),
                child: _ExerciseTile(
                  item: ex,
                  onTap: () => context.push(ex.route),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseItem {
  const _ExerciseItem({
    required this.category,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.duration,
    required this.badgeColor,
    required this.route,
    this.isFeatured = false,
  });

  final String category;
  final IconData icon;
  final String title;
  final String subtitle;
  final String duration;
  final Color badgeColor;
  final String route;
  final bool isFeatured;
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.item,
    required this.onTap,
  });

  final _ExerciseItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return AppCard(
      onTap: onTap,
      variant: item.isFeatured
          ? AppCardVariant.limeGradient
          : AppCardVariant.standard,
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: item.isFeatured
                  ? colors.surface.withValues(alpha: 0.8)
                  : item.badgeColor.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(AppDimensions.radiusCommon),
            ),
            child: Icon(
              item.icon,
              color: colors.textPrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.duration,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          AppCircleIconButton(
            icon: Icons.play_arrow_rounded,
            size: 40,
            iconSize: 20,
            backgroundColor:
                item.isFeatured ? colors.inkButton : colors.surfaceVariant,
            iconColor: item.isFeatured
                ? colors.inkButtonForeground
                : colors.textPrimary,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}
