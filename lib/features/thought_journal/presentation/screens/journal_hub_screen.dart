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

class JournalHubScreen extends StatefulWidget {
  const JournalHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<JournalHubScreen> createState() => _JournalHubScreenState();
}

class _JournalHubScreenState extends State<JournalHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late int _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _tabs = TabController(length: 2, vsync: this, initialIndex: _selectedTab)
      ..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_selectedTab != _tabs.index) setState(() => _selectedTab = _tabs.index);
  }

  @override
  void didUpdateWidget(covariant JournalHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab &&
        _tabs.index != widget.initialTab) {
      _tabs.animateTo(
        widget.initialTab,
        duration: AppDimensions.transition(context),
      );
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isThought = _selectedTab == 0;
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final tabHeight = (MediaQuery.textScalerOf(context).scale(14) * 2.5).clamp(
      48.0,
      double.infinity,
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (!keyboardOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.xl,
                  AppDimensions.lg,
                  AppDimensions.xl,
                  AppDimensions.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text('Journal', style: text.headlineMedium),
                          ),
                        ),
                        if (isThought)
                          AppCircleIconButton(
                            icon: Icons.bolt_outlined,
                            tooltip: 'Quick Capture',
                            onTap: () => context.push('/journal/quick'),
                          ),
                        const SizedBox(width: AppDimensions.sm),
                        Flexible(
                          child: FilledButton(
                            onPressed: () => context.push(
                              isThought ? '/journal/new' : '/journal/daily/new',
                            ),
                            child: Text(
                              isThought ? 'New Thought' : 'New Entry',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Material(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusLg,
                      ),
                      child: TabBar(
                        controller: _tabs,
                        labelColor: colors.textPrimary,
                        unselectedLabelColor: colors.textSecondary,
                        labelStyle: text.labelLarge,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicatorPadding: const EdgeInsets.all(
                          AppDimensions.xs,
                        ),
                        dividerColor: Colors.transparent,
                        indicator: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusMd,
                          ),
                        ),
                        tabs: [
                          Tab(
                            height: tabHeight,
                            child: const Text(
                              'Thought Journal',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Tab(
                            height: tabHeight,
                            child: const Text(
                              'Daily Journal',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: const [_ThoughtJournalTab(), _DailyJournalTab()],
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
    final actions = ref.read(thoughtFilterProvider.notifier);
    final colors = context.mindspaceColors;
    final counts = <TriggerCategory, int>{};
    for (final entry in allThoughts) {
      counts.update(entry.trigger, (count) => count + 1, ifAbsent: () => 1);
    }
    MapEntry<TriggerCategory, int>? top;
    for (final count in counts.entries) {
      if (top == null || count.value > top.value) top = count;
    }

    return CustomScrollView(
      key: const PageStorageKey('thought-journal-list'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xl),
            child: AppSearchBar(
              hintText: 'Search thoughts',
              query: filter.query,
              onChanged: actions.setQuery,
              hasFilterActive:
                  filter.trigger != null ||
                  filter.emotion != null ||
                  filter.onlyReframed,
              onClear: actions.reset,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.xl,
              vertical: AppDimensions.sm,
            ),
            child: Wrap(
              spacing: AppDimensions.sm,
              children: [
                FilterChip(
                  label: const Text('Reframed'),
                  selected: filter.onlyReframed,
                  onSelected: actions.setOnlyReframed,
                ),
                for (final trigger in TriggerCategory.values)
                  FilterChip(
                    label: Text(trigger.label),
                    selected: filter.trigger == trigger,
                    onSelected: (selected) =>
                        actions.setTrigger(selected ? trigger : null),
                  ),
                for (final emotion in ThoughtEmotion.values)
                  FilterChip(
                    label: Text(emotion.label),
                    selected: filter.emotion == emotion,
                    onSelected: (selected) =>
                        actions.setEmotion(selected ? emotion : null),
                  ),
              ],
            ),
          ),
        ),
        if (top != null && allThoughts.length >= 2)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.xl,
                0,
                AppDimensions.xl,
                AppDimensions.md,
              ),
              child: AppCard(
                variant: AppCardVariant.inner,
                padding: const EdgeInsets.all(AppDimensions.md),
                child: Row(
                  children: [
                    Icon(
                      top.key.icon,
                      color: colors.primary,
                      size: AppDimensions.iconSm,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: Text(
                        'Most frequent trigger: ${top.key.label} (${top.value})',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (thoughts.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.psychology_outlined,
              title: allThoughts.isEmpty
                  ? 'Your thought space is clear'
                  : 'No matching thoughts',
              subtitle: allThoughts.isEmpty
                  ? 'Capture a thought you would like to reflect on.'
                  : 'Try a different search or remove a filter.',
              actionLabel: allThoughts.isEmpty
                  ? 'Quick Capture'
                  : 'Reset Filters',
              onAction: allThoughts.isEmpty
                  ? () => context.push('/journal/quick')
                  : actions.reset,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.xl,
              0,
              AppDimensions.xl,
              AppDimensions.xxl,
            ),
            sliver: SliverList.builder(
              itemCount: thoughts.length,
              itemBuilder: (context, index) {
                final entry = thoughts[index];
                return _DatedEntry(
                  date: entry.createdAt,
                  previousDate: index == 0
                      ? null
                      : thoughts[index - 1].createdAt,
                  child: ThoughtCard(
                    entry: entry,
                    onTap: () => context.push('/journal/thought/${entry.id}'),
                  ),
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
    final hasEntries = ref.watch(
      journalListProvider.select((items) => items.isNotEmpty),
    );
    final query = ref.watch(journalSearchQueryProvider);
    final text = Theme.of(context).textTheme;
    return CustomScrollView(
      key: const PageStorageKey('daily-journal-list'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.xl,
              0,
              AppDimensions.xl,
              AppDimensions.md,
            ),
            child: AppSearchBar(
              hintText: 'Search daily journals',
              query: query,
              onChanged: (value) =>
                  ref.read(journalSearchQueryProvider.notifier).state = value,
              onClear: () =>
                  ref.read(journalSearchQueryProvider.notifier).state = '',
            ),
          ),
        ),
        if (entries.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.menu_book_outlined,
              title: hasEntries
                  ? 'No matching entries'
                  : 'Start your daily journal',
              subtitle: hasEntries
                  ? 'Try a different search term.'
                  : 'Write about whatever is on your mind today.',
              actionLabel: hasEntries ? null : 'Write Today',
              onAction: hasEntries
                  ? null
                  : () => context.push('/journal/daily/new'),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.xl,
              0,
              AppDimensions.xl,
              AppDimensions.xxl,
            ),
            sliver: SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return _DatedEntry(
                  date: entry.createdAt,
                  previousDate: index == 0
                      ? null
                      : entries[index - 1].createdAt,
                  child: AppCard(
                    onTap: () => context.push('/journal/daily/${entry.id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          entry.content,
                          style: text.bodyLarge,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (entry.gratitude != null) ...[
                          const SizedBox(height: AppDimensions.sm),
                          Text(
                            'Grateful for: ${entry.gratitude}',
                            style: text.bodySmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _DatedEntry extends StatelessWidget {
  const _DatedEntry({
    required this.date,
    required this.previousDate,
    required this.child,
  });

  final DateTime date;
  final DateTime? previousDate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!DateUtils.isSameDay(date, previousDate)) ...[
            Semantics(
              header: true,
              child: Text(
                AppDateUtils.formatShortDate(date),
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: context.mindspaceColors.primary),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
          ],
          child,
        ],
      ),
    );
  }
}
