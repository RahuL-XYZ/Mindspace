import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../data/finance_models.dart';
import '../../providers/finance_provider.dart';

class PersonalLifeScreen extends ConsumerWidget {
  const PersonalLifeScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayKey = AppDateUtils.dayKey(DateTime.now());
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab.clamp(0, 2),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Personal life'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Relationships'),
              Tab(text: 'Memories'),
              Tab(text: 'Achievements'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _RelationshipsTab(dayKey: todayKey),
            _MemoriesTab(dayKey: todayKey),
            _AchievementsTab(dayKey: todayKey),
          ],
        ),
      ),
    );
  }
}

class _RelationshipsTab extends ConsumerWidget {
  const _RelationshipsTab({required this.dayKey});
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(relationshipActivitiesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_rel',
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log'),
      ),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'No relationship logs',
              subtitle: 'Record meaningful moments with family and friends.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.people_outline_rounded),
                      title: Text(item.personOrGroup),
                      subtitle: Text('${item.activity} · ${item.dayKey}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => updateFinance(
                          ref,
                          (repo) => repo.deleteRelationshipActivity(item.id),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final personCtrl = TextEditingController();
    final activityCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log connection'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: personCtrl,
              decoration: const InputDecoration(labelText: 'Person or group'),
            ),
            TextField(
              controller: activityCtrl,
              decoration: const InputDecoration(labelText: 'Activity'),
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
    final person = personCtrl.text.trim();
    final activity = activityCtrl.text.trim();
    personCtrl.dispose();
    activityCtrl.dispose();
    if (ok == true && person.isNotEmpty && activity.isNotEmpty) {
      await updateFinance(
        ref,
        (repo) => repo.saveRelationshipActivity(
          RelationshipActivity(
            id: const Uuid().v4(),
            dayKey: dayKey,
            personOrGroup: person,
            activity: activity,
            recordedAt: DateTime.now(),
          ),
        ),
      );
    }
  }
}

class _MemoriesTab extends ConsumerWidget {
  const _MemoriesTab({required this.dayKey});
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(memoriesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_memory',
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Memory'),
      ),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.photo_album_outlined,
              title: 'No memories yet',
              subtitle: 'Save personal highlights and moments worth remembering.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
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
                                item.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Text(item.dayKey),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => updateFinance(
                                ref,
                                (repo) => repo.deleteMemory(item.id),
                              ),
                            ),
                          ],
                        ),
                        Text(item.story),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final storyCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save memory'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: storyCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Story'),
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
    final title = titleCtrl.text.trim();
    final story = storyCtrl.text.trim();
    titleCtrl.dispose();
    storyCtrl.dispose();
    if (ok == true && title.isNotEmpty && story.isNotEmpty) {
      await updateFinance(
        ref,
        (repo) => repo.saveMemory(
          MemoryItem(
            id: const Uuid().v4(),
            dayKey: dayKey,
            title: title,
            story: story,
            recordedAt: DateTime.now(),
          ),
        ),
      );
    }
  }
}

class _AchievementsTab extends ConsumerWidget {
  const _AchievementsTab({required this.dayKey});
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(achievementsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_ach',
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Win'),
      ),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.workspace_premium_outlined,
              title: 'No achievements logged',
              subtitle: 'Celebrate personal milestones big and small.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.workspace_premium_outlined),
                      title: Text(item.title),
                      subtitle: Text(
                        item.reflection == null
                            ? item.dayKey
                            : '${item.dayKey} · ${item.reflection}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => updateFinance(
                          ref,
                          (repo) => repo.deleteAchievement(item.id),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log achievement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Achievement'),
            ),
            TextField(
              controller: refCtrl,
              decoration: const InputDecoration(
                labelText: 'Reflection (optional)',
              ),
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
    final title = titleCtrl.text.trim();
    final reflection = refCtrl.text.trim();
    titleCtrl.dispose();
    refCtrl.dispose();
    if (ok == true && title.isNotEmpty) {
      await updateFinance(
        ref,
        (repo) => repo.saveAchievement(
          PersonalAchievement(
            id: const Uuid().v4(),
            dayKey: dayKey,
            title: title,
            reflection: reflection.isEmpty ? null : reflection,
            recordedAt: DateTime.now(),
          ),
        ),
      );
    }
  }
}
