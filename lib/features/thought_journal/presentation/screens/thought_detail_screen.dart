import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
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
      return Container(
        decoration: AppDecorations.screenBackdrop(colors),
        child: const Scaffold(
          backgroundColor: Colors.transparent,
          appBar: MindspaceAppBar(title: 'Thought'),
          body: Center(child: Text('Thought entry not found.')),
        ),
      );
    }

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: MindspaceAppBar(
          title: 'Thought Detail',
          actions: [
            IconButton(
              onPressed: () =>
                  context.push('/journal/thought/${entry.id}/edit'),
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
        body: SafeArea(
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
                    backgroundColor:
                        entry.emotion.color.withValues(alpha: 0.18),
                  ),
                  Chip(
                    label: Text('Before: ${entry.intensityBefore}/10'),
                  ),
                  if (entry.intensityAfter != null)
                    Chip(
                      label: Text('After: ${entry.intensityAfter}/10'),
                      backgroundColor: colors.secondarySoft,
                    ),
                ],
              ),
              const SizedBox(height: AppDimensions.xl),
              _DetailSection(
                title: 'The Thought',
                body: entry.thought,
              ),
              if (entry.fearedOutcome != null)
                _DetailSection(
                  title: 'What I was afraid might happen',
                  body: entry.fearedOutcome!,
                ),
              if (entry.supportingEvidence != null)
                _DetailSection(
                  title: 'Evidence supporting this thought',
                  body: entry.supportingEvidence!,
                ),
              if (entry.opposingEvidence != null)
                _DetailSection(
                  title: 'Evidence against this thought',
                  body: entry.opposingEvidence!,
                ),
              if (entry.alternativePerspective != null)
                _DetailSection(
                  title: 'What I would tell a friend',
                  body: entry.alternativePerspective!,
                ),
              if (entry.balancedThought != null)
                _DetailSection(
                  title: 'Balanced alternative thought',
                  body: entry.balancedThought!,
                  highlight: true,
                ),
              if (entry.notes != null)
                _DetailSection(
                  title: 'Notes',
                  body: entry.notes!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.body,
    this.highlight = false,
  });

  final String title;
  final String body;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.lg),
      child: AppCard(
        variant:
            highlight ? AppCardVariant.limeGradient : AppCardVariant.standard,
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: highlight ? colors.textPrimary : colors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(body, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
