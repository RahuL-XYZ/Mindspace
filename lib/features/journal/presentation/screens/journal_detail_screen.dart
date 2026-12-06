import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/entry_section.dart';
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

    if (entry == null) {
      return const Scaffold(
        appBar: MindspaceAppBar(title: 'Journal Entry'),
        body: Center(child: Text('Journal entry not found.')),
      );
    }

    return Scaffold(
      appBar: MindspaceAppBar(
        title: 'Journal Entry',
        actions: [
          IconButton(
            onPressed: () => context.push('/journal/daily/${entry.id}/edit'),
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
      body: AppContent(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.xl),
          children: [
            Text(
              AppDateUtils.formatFullDate(entry.createdAt),
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: AppDimensions.xl),
            EntrySection(
              title: 'Reflection',
              body: entry.content,
              highlight: true,
            ),
            if (entry.highlights != null)
              EntrySection(
                title: 'What went well today',
                body: entry.highlights!,
              ),
            if (entry.challenges != null)
              EntrySection(
                title: 'What made me uncomfortable',
                body: entry.challenges!,
              ),
            if (entry.gratitude != null)
              EntrySection(
                title: 'What I am grateful for',
                body: entry.gratitude!,
              ),
            if (entry.lessons != null)
              EntrySection(title: 'What I learned today', body: entry.lessons!),
            if (entry.bothering != null)
              EntrySection(
                title: 'What was bothering my mind',
                body: entry.bothering!,
              ),
            if (entry.tomorrow != null)
              EntrySection(
                title: 'What I can improve tomorrow',
                body: entry.tomorrow!,
              ),
          ],
        ),
      ),
    );
  }
}
