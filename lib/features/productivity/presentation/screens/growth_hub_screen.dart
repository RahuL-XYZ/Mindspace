import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../data/productivity_models.dart';
import '../../providers/productivity_provider.dart';

class GrowthHubScreen extends ConsumerWidget {
  const GrowthHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayKey = AppDateUtils.dayKey(DateTime.now());
    return DefaultTabController(
      length: 4,
      initialIndex: initialTab.clamp(0, 3),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Growth & learning'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Goals'),
              Tab(text: 'Reading'),
              Tab(text: 'Learning'),
              Tab(text: 'Challenges'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _GoalsTab(),
            _ReadingTab(),
            _LearningTab(dayKey: todayKey),
            _ChallengesTab(dayKey: todayKey),
          ],
        ),
      ),
    );
  }
}

class _GoalsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_goal',
        onPressed: () => _addGoal(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Goal'),
      ),
      body: goals.isEmpty
          ? const EmptyState(
              icon: Icons.flag_outlined,
              title: 'No goals yet',
              subtitle: 'Track measurable personal and career goals.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: goals.length,
              itemBuilder: (context, i) {
                final goal = goals[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                goal.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'Increment progress',
                              onPressed: () {
                                final next = goal.currentValue + 1;
                                updateProductivity(
                                  ref,
                                  (repo) => repo.saveGoal(
                                    goal.copyWith(
                                      currentValue: next,
                                      completed: next >= goal.targetValue,
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => updateProductivity(
                                ref,
                                (repo) => repo.deleteGoal(goal.id),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${goal.currentValue.toStringAsFixed(0)} / '
                          '${goal.targetValue.toStringAsFixed(0)} ${goal.unit}',
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        LinearProgressIndicator(
                          value: goal.progress,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addGoal(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '10');
    final unitCtrl = TextEditingController(text: 'hours');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Target value'),
            ),
            TextField(
              controller: unitCtrl,
              decoration: const InputDecoration(labelText: 'Unit'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final target = double.tryParse(targetCtrl.text.trim()) ?? 0;
      if (target > 0) {
        await updateProductivity(
          ref,
          (repo) => repo.saveGoal(
            GoalItem(
              id: const Uuid().v4(),
              title: titleCtrl.text.trim(),
              targetValue: target,
              unit: unitCtrl.text.trim().isEmpty
                  ? 'units'
                  : unitCtrl.text.trim(),
            ),
          ),
        );
      }
    }
    titleCtrl.dispose();
    targetCtrl.dispose();
    unitCtrl.dispose();
  }
}

class _ReadingTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books = ref.watch(booksProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_book',
        onPressed: () => _addBook(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Book'),
      ),
      body: books.isEmpty
          ? const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No books yet',
              subtitle: 'Track what you are reading and your page progress.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: books.length,
              itemBuilder: (context, i) {
                final book = books[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                book.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              tooltip: 'Add 10 pages',
                              onPressed: () {
                                final next = (book.currentPage + 10)
                                    .clamp(0, book.totalPages);
                                updateProductivity(
                                  ref,
                                  (repo) => repo.saveBook(
                                    book.copyWith(
                                      currentPage: next,
                                      status: next >= book.totalPages
                                          ? BookStatus.finished
                                          : BookStatus.reading,
                                      updatedAt: DateTime.now(),
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => updateProductivity(
                                ref,
                                (repo) => repo.deleteBook(book.id),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${book.author} · ${book.status.label} · '
                          '${book.currentPage}/${book.totalPages} pages',
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        LinearProgressIndicator(
                          value: book.progress,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addBook(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final authorCtrl = TextEditingController();
    final pagesCtrl = TextEditingController(text: '250');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add book'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: authorCtrl,
              decoration: const InputDecoration(labelText: 'Author'),
            ),
            TextField(
              controller: pagesCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Total pages'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final pages = int.tryParse(pagesCtrl.text.trim()) ?? 0;
      if (pages >= 1) {
        await updateProductivity(
          ref,
          (repo) => repo.saveBook(
            BookItem(
              id: const Uuid().v4(),
              title: titleCtrl.text.trim(),
              author: authorCtrl.text.trim().isEmpty
                  ? 'Unknown'
                  : authorCtrl.text.trim(),
              totalPages: pages,
              updatedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
    titleCtrl.dispose();
    authorCtrl.dispose();
    pagesCtrl.dispose();
  }
}

class _LearningTab extends ConsumerWidget {
  const _LearningTab({required this.dayKey});
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(learningEntriesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_learning',
        onPressed: () => _addLearning(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log'),
      ),
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.school_outlined,
              title: 'No learning logs',
              subtitle: 'Record study sessions and key takeaways.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final item = entries[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.school_outlined),
                      title: Text(item.topic),
                      subtitle: Text(
                        '${item.dayKey} · ${item.minutes} min'
                        '${item.note == null ? '' : '\n${item.note}'}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => updateProductivity(
                          ref,
                          (repo) => repo.deleteLearning(item.id),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addLearning(BuildContext context, WidgetRef ref) async {
    final topicCtrl = TextEditingController();
    final minCtrl = TextEditingController(text: '30');
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log learning'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: topicCtrl,
              decoration: const InputDecoration(labelText: 'Topic'),
            ),
            TextField(
              controller: minCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Minutes'),
            ),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && topicCtrl.text.trim().isNotEmpty) {
      final min = int.tryParse(minCtrl.text.trim()) ?? 0;
      if (min >= 1 && min <= 1440) {
        final note = noteCtrl.text.trim();
        await updateProductivity(
          ref,
          (repo) => repo.saveLearning(
            LearningEntry(
              id: const Uuid().v4(),
              dayKey: dayKey,
              topic: topicCtrl.text.trim(),
              minutes: min,
              note: note.isEmpty ? null : note,
              recordedAt: DateTime.now(),
            ),
          ),
        );
      }
    }
    topicCtrl.dispose();
    minCtrl.dispose();
    noteCtrl.dispose();
  }
}

class _ChallengesTab extends ConsumerWidget {
  const _ChallengesTab({required this.dayKey});
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final challenges = ref.watch(challengesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_challenge',
        onPressed: () => _addChallenge(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Challenge'),
      ),
      body: challenges.isEmpty
          ? const EmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'No active challenges',
              subtitle: 'Start a 7, 14, or 30-day personal challenge.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: challenges.length,
              itemBuilder: (context, i) {
                final c = challenges[i];
                final doneToday = c.completedDayKeys.contains(dayKey);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: () => updateProductivity(
                                ref,
                                (repo) => repo.saveChallenge(c.toggleDay(dayKey)),
                              ),
                              child: Text(doneToday ? 'Done today' : 'Check in'),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => updateProductivity(
                                ref,
                                (repo) => repo.deleteChallenge(c.id),
                              ),
                            ),
                          ],
                        ),
                        Text('${c.completedCount} / ${c.durationDays} days'),
                        const SizedBox(height: AppDimensions.xs),
                        LinearProgressIndicator(
                          value: c.progress,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addChallenge(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '30');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New challenge'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Challenge name'),
            ),
            TextField(
              controller: daysCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Duration (days)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final days = int.tryParse(daysCtrl.text.trim()) ?? 0;
      if (days >= 1 && days <= 365) {
        await updateProductivity(
          ref,
          (repo) => repo.saveChallenge(
            ChallengeItem(
              id: const Uuid().v4(),
              title: titleCtrl.text.trim(),
              startDayKey: dayKey,
              durationDays: days,
            ),
          ),
        );
      }
    }
    titleCtrl.dispose();
    daysCtrl.dispose();
  }
}
