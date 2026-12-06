import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/entry_section.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../providers/thought_provider.dart';

/// Full read view for a [ThoughtEntry] with edit and delete actions.
class ThoughtDetailScreen extends ConsumerWidget {
  const ThoughtDetailScreen({super.key, required this.thoughtId});

  final String thoughtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thoughts = ref.watch(thoughtListProvider);
    final entry = thoughts.where((t) => t.id == thoughtId).firstOrNull;
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    if (entry == null) {
      return const Scaffold(
        appBar: MindspaceAppBar(title: 'Thought'),
        body: Center(child: Text('Thought entry not found.')),
      );
    }

    return Scaffold(
      appBar: MindspaceAppBar(
        title: 'Thought Detail',
        actions: [
          IconButton(
            onPressed: () => context.push('/journal/thought/${entry.id}/edit'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: () async {
              final confirmed = await ConfirmDialog.show(
                context,
                title: 'Delete this thought?',
                message: 'This entry will be permanently removed.',
                confirmLabel: 'Delete',
                isDestructive: true,
              );
              if (confirmed && context.mounted) {
                await ref
                    .read(thoughtListProvider.notifier)
                    .deleteThought(entry.id);
                if (context.mounted) context.pop();
              }
            },
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Delete',
          ),
        ],
      ),
      body: AppContent(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.xl),
          children: [
            Text(entry.title, style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppDimensions.xs),
            Text(
              AppDateUtils.formatDateTime(entry.createdAt),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            Wrap(
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.sm,
              children: [
                Chip(
                  avatar: Icon(entry.trigger.icon, size: 16),
                  label: Text(entry.trigger.label),
                ),
                Chip(
                  label: Text(entry.emotion.label),
                  backgroundColor: entry.emotion.color.withValues(alpha: 0.18),
                ),
                Chip(label: Text('Before: ${entry.intensityBefore}/10')),
                if (entry.intensityAfter != null)
                  Chip(
                    label: Text('After: ${entry.intensityAfter}/10'),
                    backgroundColor: colors.secondarySoft,
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.xl),
            EntrySection(title: 'The Thought', body: entry.thought),
            if (entry.fearedOutcome != null)
              EntrySection(
                title: 'What I was afraid might happen',
                body: entry.fearedOutcome!,
              ),
            if (entry.supportingEvidence != null)
              EntrySection(
                title: 'Evidence supporting this thought',
                body: entry.supportingEvidence!,
              ),
            if (entry.opposingEvidence != null)
              EntrySection(
                title: 'Evidence against this thought',
                body: entry.opposingEvidence!,
              ),
            if (entry.alternativePerspective != null)
              EntrySection(
                title: 'What I would tell a friend',
                body: entry.alternativePerspective!,
              ),
            if (entry.balancedThought != null)
              EntrySection(
                title: 'Balanced alternative thought',
                body: entry.balancedThought!,
                highlight: true,
              ),
            if (entry.notes != null)
              EntrySection(title: 'Notes', body: entry.notes!),
          ],
        ),
      ),
    );
  }
}
