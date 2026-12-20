import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/choice_filter_row.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/wellness_illustration.dart';
import '../../../soundscapes/presentation/widgets/soundscape_card.dart';
import '../../../soundscapes/presentation/widgets/soundscape_mini_player.dart';
import '../../../soundscapes/providers/soundscapes_provider.dart';
import '../../providers/exercises_provider.dart';

class ExercisesScreen extends ConsumerStatefulWidget {
  const ExercisesScreen({super.key});

  @override
  ConsumerState<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends ConsumerState<ExercisesScreen> {
  String _query = '';
  String _category = 'All';

  static const _categories = [
    'All',
    'Sounds',
    'Breathing',
    'Grounding',
    'Reframing',
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final query = _query.trim().toLowerCase();
    final showSounds = _category == 'All' || _category == 'Sounds';
    final soundState = ref.watch(soundscapesProvider);
    final soundNotifier = ref.read(soundscapesProvider.notifier);
    final matchingSounds = showSounds
        ? soundState.items.where((s) {
            if (query.isEmpty) return true;
            return s.title.toLowerCase().contains(query) ||
                s.description.toLowerCase().contains(query) ||
                s.category.label.toLowerCase().contains(query);
          }).toList()
        : const [];
    final previewSounds = _category == 'Sounds'
        ? matchingSounds
        : matchingSounds.take(2).toList();

    final exercises = _category == 'Sounds'
        ? const <_ExerciseItem>[]
        : _ExerciseItem.items.where((item) {
            return (_category == 'All' || item.category == _category) &&
                (item.title.toLowerCase().contains(query) ||
                    item.description.toLowerCase().contains(query) ||
                    item.duration.toLowerCase().contains(query));
          }).toList();

    final hasResults = previewSounds.isNotEmpty || exercises.isNotEmpty;

    return Scaffold(
      bottomNavigationBar: const SafeArea(
        top: false,
        child: SoundscapeMiniPlayer(),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppDimensions.pagePadding,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Row(
              children: [
                if (Navigator.of(context).canPop()) ...[
                  AppCircleIconButton(
                    tooltip: 'Back',
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Calm Your Mind', style: text.headlineMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),
            AppSearchBar(
              hintText: 'Search exercises',
              query: _query,
              onChanged: (value) => setState(() => _query = value),
              hasFilterActive: _query.isNotEmpty,
              onClear: () => setState(() => _query = ''),
            ),
            const SizedBox(height: AppDimensions.sm),
            ChoiceFilterRow(
              values: _categories,
              selected: _category,
              labelFor: (value) => value,
              onSelected: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: AppDimensions.lg),
            if (!hasResults)
              const EmptyState(
                icon: Icons.search_rounded,
                title: 'No matching calm tools',
                subtitle: 'Try a different search or category.',
              )
            else ...[
              if (previewSounds.isNotEmpty) ...[
                SectionHeader(
                  title: 'Soundscapes',
                  actionLabel: 'View All',
                  onAction: () => context.push('/soundscapes'),
                ),
                Text(
                  'Ambient nature sounds for calm, focus, and sleep.',
                  style: text.bodySmall,
                ),
                const SizedBox(height: AppDimensions.md),
                AdaptiveCardGrid(
                  children: [
                    for (final sound in previewSounds)
                      SizedBox(
                        height: 152,
                        child: SoundscapeCard(
                          soundscape: sound,
                          compact: true,
                          isActive: soundState.activeSoundId == sound.id,
                          isPlaying:
                              soundState.activeSoundId == sound.id &&
                              soundState.isPlaying,
                          onTap: () {
                            soundNotifier.selectSound(sound.id, autoPlay: true);
                            context.push('/soundscapes/player');
                          },
                          onPlayTap: () => soundNotifier.selectSound(
                            sound.id,
                            autoPlay: true,
                            toggleIfActive: true,
                          ),
                          onFavouriteTap: () =>
                              soundNotifier.toggleFavourite(sound.id),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xl),
              ],
              if (exercises.isNotEmpty) ...[
                const SectionHeader(title: 'Mindfulness exercises'),
                for (final item in exercises)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppDimensions.md),
                    child: _ExerciseCard(item: item),
                  ),
              ],
            ],
            const SizedBox(height: AppDimensions.sm),
            const _ReflectionPrompt(),
          ],
        ),
      ),
    );
  }
}

class _ReflectionPrompt extends ConsumerWidget {
  const _ReflectionPrompt();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final prompt = ref.watch(exercisesProvider).currentPrompt;
    return AppCard(
      color: colors.surfaceElevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IllustratedCopy(
            motif: WellnessMotif.journal,
            color: colors.accentOchre,
            size: 40,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reflection prompt',
                  style: text.labelLarge?.copyWith(color: colors.primary),
                ),
                const SizedBox(height: AppDimensions.xs),
                AnimatedSwitcher(
                  duration: AppDimensions.transition(context),
                  child: Text(
                    prompt,
                    key: ValueKey(prompt),
                    style: text.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: AppDimensions.sm,
            runSpacing: AppDimensions.xs,
            children: [
              TextButton.icon(
                onPressed: () => context.push(
                  '/journal/daily/new?prompt=${Uri.encodeComponent(prompt)}',
                ),
                icon: const Icon(Icons.edit_note_rounded),
                label: const Text('Journal this prompt'),
              ),
              TextButton.icon(
                onPressed: () =>
                    ref.read(exercisesProvider.notifier).nextPrompt(),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: AppDimensions.iconSm,
                ),
                label: const Text('Another prompt'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExerciseItem {
  const _ExerciseItem({
    required this.category,
    required this.motif,
    required this.title,
    required this.description,
    required this.duration,
    required this.route,
    this.featured = false,
  });

  final String category;
  final WellnessMotif motif;
  final String title;
  final String description;
  final String duration;
  final String route;
  final bool featured;

  static const items = [
    _ExerciseItem(
      category: 'Breathing',
      motif: WellnessMotif.wind,
      title: 'Guided Breathing',
      description: 'Box breathing, 4-7-8, slow, or custom timer',
      duration: 'Timed session',
      route: '/exercises/breathing',
      featured: true,
    ),
    _ExerciseItem(
      category: 'Grounding',
      motif: WellnessMotif.ridge,
      title: '5-4-3-2-1 Grounding',
      description: 'Use your senses to return to the present moment',
      duration: '5 steps',
      route: '/exercises/grounding',
    ),
    _ExerciseItem(
      category: 'Reframing',
      motif: WellnessMotif.branches,
      title: 'Thought Reframing',
      description: 'Explore a more balanced perspective on a thought',
      duration: '6 steps',
      route: '/exercises/reframe',
    ),
    _ExerciseItem(
      category: 'Breathing',
      motif: WellnessMotif.stillness,
      title: 'Mindful Pause',
      description: 'A quiet timer for a moment of stillness',
      duration: '1, 3, 5, or 10 min',
      route: '/exercises/pause',
    ),
  ];
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.item});

  final _ExerciseItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;
    void start() => context.push(item.route);
    final accent = switch (item.motif) {
      WellnessMotif.ridge => colors.accentOchre,
      WellnessMotif.branches => colors.accentCoral,
      WellnessMotif.stillness => colors.accentBlue,
      _ => colors.primary,
    };

    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          style: item.featured ? text.titleLarge : text.titleMedium,
        ),
        const SizedBox(height: AppDimensions.xs),
        Text(item.description, style: text.bodySmall),
        const SizedBox(height: AppDimensions.xs),
        Text(item.duration, style: text.labelSmall?.copyWith(color: accent)),
      ],
    );

    if (item.featured) {
      return AppCard(
        variant: AppCardVariant.accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IllustratedCopy(
              motif: item.motif,
              color: accent,
              size: 56,
              child: description,
            ),
            const SizedBox(height: AppDimensions.sm),
            FilledButton.icon(
              onPressed: start,
              icon: const Icon(
                Icons.play_arrow_rounded,
                size: AppDimensions.iconSm,
              ),
              label: const Text('Start breathing'),
            ),
          ],
        ),
      );
    }

    return AppCard(
      onTap: start,
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Semantics(
        label: 'Start ${item.title}',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.xs),
                child: WellnessIllustration(
                  motif: item.motif,
                  color: accent,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(child: description),
            const SizedBox(width: AppDimensions.sm),
            Icon(
              Icons.play_arrow_rounded,
              color: colors.textSecondary,
              size: AppDimensions.iconMd,
            ),
          ],
        ),
      ),
    );
  }
}

class _IllustratedCopy extends StatelessWidget {
  const _IllustratedCopy({
    required this.motif,
    required this.color,
    required this.size,
    required this.child,
  });

  final WellnessMotif motif;
  final Color color;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelSpace = MediaQuery.textScalerOf(context).scale(14) * 14;
        return Row(
          children: [
            Expanded(child: child),
            if (constraints.maxWidth >=
                labelSpace + size + AppDimensions.md) ...[
              const SizedBox(width: AppDimensions.md),
              WellnessIllustration(
                motif: motif,
                color: color.withValues(alpha: 0.75),
                size: size,
              ),
            ],
          ],
        );
      },
    );
  }
}
