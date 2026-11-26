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
import '../../providers/journal_provider.dart';

/// Read view for a [JournalEntry] with edit and delete actions.
class JournalDetailScreen extends ConsumerWidget {
  const JournalDetailScreen({super.key, required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(journalListProvider);
    final entry = entries.where((e) => e.id == entryId).firstOrNull;
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    if (entry == null) {
      return Container(
        decoration: AppDecorations.screenBackdrop(colors),
        child: const Scaffold(
          backgroundColor: Colors.transparent,
          appBar: MindspaceAppBar(title: 'Journal Entry'),
          body: Center(child: Text('Journal entry not found.')),
        ),
      );
    }

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: MindspaceAppBar(
          title: AppDateUtils.formatShortDate(entry.createdAt),
          actions: [
            IconButton(
              onPressed: () =>
                  context.push('/journal/daily/${entry.id}/edit'),
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit',
            ),
            IconButton(
              onPressed: () async {
                final confirmed = await ConfirmDialog.show(
                  context,
                  title: 'Delete journal entry?',
                  message: 'This entry will be permanently removed.',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
                if (confirmed && context.mounted) {
                  await ref
                      .read(journalListProvider.notifier)
                      .deleteEntry(entry.id);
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
              Text(
                AppDateUtils.formatFullDate(entry.createdAt),
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppDimensions.xl),
              _PromptCard(title: "Today's Reflection", body: entry.content),
              if (entry.highlights != null)
                _PromptCard(
                  title: 'What went well today',
                  body: entry.highlights!,
                ),
              if (entry.challenges != null)
                _PromptCard(
                  title: 'What made me uncomfortable',
                  body: entry.challenges!,
                ),
              if (entry.gratitude != null)
                _PromptCard(
                  title: 'What I am grateful for',
                  body: entry.gratitude!,
                ),
              if (entry.lessons != null)
                _PromptCard(
                  title: 'What I learned today',
                  body: entry.lessons!,
                ),
              if (entry.bothering != null)
                _PromptCard(
                  title: 'What was bothering my mind',
                  body: entry.bothering!,
                ),
              if (entry.tomorrow != null)
                _PromptCard(
                  title: 'What I can improve tomorrow',
                  body: entry.tomorrow!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.lg),
      child: AppCard(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.primary,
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
