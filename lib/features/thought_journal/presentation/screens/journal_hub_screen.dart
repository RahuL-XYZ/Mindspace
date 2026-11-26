import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../journal/providers/journal_provider.dart';
import '../../data/models/thought_entry.dart';
import '../../providers/thought_provider.dart';
import '../widgets/thought_card.dart';

/// Journal tab hosting both Thought Journal and Daily Journal in the reference style.
class JournalHubScreen extends ConsumerStatefulWidget {
  const JournalHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<JournalHubScreen> createState() => _JournalHubScreenState();
}

class _JournalHubScreenState extends ConsumerState<JournalHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant JournalHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab &&
        _tabController.index != widget.initialTab) {
      _tabController.animateTo(widget.initialTab);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isThoughtTab = _tabController.index == 0;
    final colors = context.mindspaceColors;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(
            bottom: AppDimensions.navBarHeight + AppDimensions.lg,
          ),
          child: FloatingActionButton.extended(
            onPressed: () {
              if (isThoughtTab) {
                context.push('/journal/new');
              } else {
                context.push('/journal/daily/new');
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(isThoughtTab ? 'New Thought' : 'New Entry'),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.xl,
                AppDimensions.md,
                AppDimensions.xl,
                AppDimensions.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Journal',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isThoughtTab)
                    AppCircleIconButton(
                      icon: Icons.bolt_rounded,
                      size: 42,
                      backgroundColor: colors.primary,
                      iconColor: AppColors.textPrimaryLight,
                      tooltip: 'Quick Capture',
                      onTap: () => context.push('/journal/quick'),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xl),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusPill),
                  border: Border.all(color: colors.border),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: colors.primary,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusPill),
                  ),
                  labelColor: AppColors.textPrimaryLight,
                  unselectedLabelColor: colors.textSecondary,
                  labelStyle: theme.textTheme.labelLarge,
                  tabs: const [
                    Tab(text: 'Thought Journal'),
                    Tab(text: 'Daily Journal'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  _ThoughtJournalTab(),
                  _DailyJournalTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThoughtJournalTab extends ConsumerWidget {
  const _ThoughtJournalTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thoughts = ref.watch(filteredThoughtsProvider);
    final allThoughts = ref.watch(thoughtListProvider);
    final filter = ref.watch(thoughtFilterProvider);
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    TriggerCategory? topTrigger;
    int topTriggerCount = 0;
    if (allThoughts.isNotEmpty) {
      final counts = <TriggerCategory, int>{};
      for (final t in allThoughts) {
        counts.update(t.trigger, (v) => v + 1, ifAbsent: () => 1);
      }
      for (final entry in counts.entries) {
        if (entry.value > topTriggerCount) {
          topTrigger = entry.key;
          topTriggerCount = entry.value;
        }
      }
    }

    final hasFilters = filter.query.isNotEmpty ||
        filter.trigger != null ||
        filter.emotion != null ||
        filter.onlyReframed;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.xl,
            AppDimensions.sm,
            AppDimensions.xl,
            AppDimensions.sm,
          ),
          child: AppSearchBar(
            hintText: 'Search thoughts, triggers, or reframes...',
            onChanged: (v) =>
                ref.read(thoughtFilterProvider.notifier).setQuery(v),
            hasFilterActive: hasFilters,
            onClear: () => ref.read(thoughtFilterProvider.notifier).reset(),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimensions.xl),
            children: [
              FilterChip(
                label: const Text('Reframed'),
                selected: filter.onlyReframed,
                onSelected: (v) => ref
                    .read(thoughtFilterProvider.notifier)
                    .setOnlyReframed(v),
              ),
              const SizedBox(width: AppDimensions.sm),
              ...TriggerCategory.values.map((t) {
                final selected = filter.trigger == t;
                return Padding(
                  padding: const EdgeInsets.only(right: AppDimensions.sm),
                  child: FilterChip(
                    label: Text(t.label),
                    selected: selected,
                    onSelected: (val) => ref
                        .read(thoughtFilterProvider.notifier)
                        .setTrigger(val ? t : null),
                  ),
                );
              }),
              ...ThoughtEmotion.values.map((e) {
                final selected = filter.emotion == e;
                return Padding(
                  padding: const EdgeInsets.only(right: AppDimensions.sm),
                  child: FilterChip(
                    label: Text(e.label),
                    selected: selected,
                    onSelected: (val) => ref
                        .read(thoughtFilterProvider.notifier)
                        .setEmotion(val ? e : null),
                  ),
                );
              }),
            ],
          ),
        ),
        if (topTrigger != null && allThoughts.length >= 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.xl,
              AppDimensions.sm,
              AppDimensions.xl,
              0,
            ),
            child: AppCard(
              variant: AppCardVariant.inner,
              radius: AppDimensions.radiusMd,
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.md,
                vertical: AppDimensions.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    topTrigger.icon,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text(
                      'Most frequent trigger: ${topTrigger.label} ($topTriggerCount)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: thoughts.isEmpty
              ? EmptyState(
                  icon: Icons.psychology_outlined,
                  title: allThoughts.isEmpty
                      ? 'Your thought space is clear'
                      : 'No matching thoughts',
                  subtitle: allThoughts.isEmpty
                      ? 'Capture an anxious or recurring thought to explore it gently and find balance.'
                      : 'Try adjusting your search or filter chips.',
                  actionLabel:
                      allThoughts.isEmpty ? 'Quick Capture' : 'Reset Filters',
                  onAction: () {
                    if (allThoughts.isEmpty) {
                      context.push('/journal/quick');
                    } else {
                      ref.read(thoughtFilterProvider.notifier).reset();
                    }
                  },
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.xl,
                    AppDimensions.md,
                    AppDimensions.xl,
                    160,
                  ),
                  itemCount: thoughts.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDimensions.md),
                  itemBuilder: (context, index) {
                    final entry = thoughts[index];
                    return ThoughtCard(
                      entry: entry,
                      onTap: () =>
                          context.push('/journal/thought/${entry.id}'),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _DailyJournalTab extends ConsumerWidget {
  const _DailyJournalTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(filteredJournalEntriesProvider);
    final allEntries = ref.watch(journalListProvider);
    final query = ref.watch(journalSearchQueryProvider);
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.xl,
            AppDimensions.sm,
            AppDimensions.xl,
            AppDimensions.sm,
          ),
          child: AppSearchBar(
            hintText: 'Search daily journals...',
            onChanged: (v) =>
                ref.read(journalSearchQueryProvider.notifier).state = v,
            hasFilterActive: query.isNotEmpty,
            onClear: () =>
                ref.read(journalSearchQueryProvider.notifier).state = '',
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? EmptyState(
                  icon: Icons.menu_book_rounded,
                  title: allEntries.isEmpty
                      ? 'Start your daily journal'
                      : 'No matching entries',
                  subtitle: allEntries.isEmpty
                      ? 'Reflect on what went well, what you are grateful for, and what is on your mind.'
                      : 'Try a different search term.',
                  actionLabel: allEntries.isEmpty ? 'Write Today' : null,
                  onAction: allEntries.isEmpty
                      ? () => context.push('/journal/daily/new')
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.xl,
                    AppDimensions.md,
                    AppDimensions.xl,
                    160,
                  ),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDimensions.md),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return AppCard(
                      onTap: () =>
                          context.push('/journal/daily/${entry.id}'),
                      padding: const EdgeInsets.all(AppDimensions.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusPill,
                              ),
                            ),
                            child: Text(
                              AppDateUtils.formatFullDate(entry.createdAt),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.sm),
                          Text(
                            entry.content,
                            style: theme.textTheme.bodyMedium,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (entry.gratitude != null) ...[
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              'Grateful for: ${entry.gratitude}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
