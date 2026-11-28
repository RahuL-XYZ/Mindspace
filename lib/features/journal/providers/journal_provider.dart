import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../sync/providers/sync_provider.dart';
import '../data/models/journal_entry.dart';
import '../data/repositories/journal_repository.dart';

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return JournalRepository();
});

class JournalNotifier extends Notifier<List<JournalEntry>> {
  @override
  List<JournalEntry> build() {
    return ref.watch(journalRepositoryProvider).getAll();
  }

  Future<void> saveEntry(JournalEntry entry) async {
    await ref.read(journalRepositoryProvider).save(entry);
    state = ref.read(journalRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushJournal(entry));
  }

  Future<void> deleteEntry(String id) async {
    await ref.read(journalRepositoryProvider).delete(id);
    state = ref.read(journalRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.deleteJournal(id));
  }

  void refresh() {
    state = ref.read(journalRepositoryProvider).getAll();
  }
}

final journalListProvider =
    NotifierProvider<JournalNotifier, List<JournalEntry>>(
  JournalNotifier.new,
);

final journalSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredJournalEntriesProvider = Provider<List<JournalEntry>>((ref) {
  final entries = ref.watch(journalListProvider);
  final query = ref.watch(journalSearchQueryProvider).trim().toLowerCase();
  if (query.isEmpty) return entries;

  return entries.where((e) {
    return e.content.toLowerCase().contains(query) ||
        (e.gratitude?.toLowerCase().contains(query) ?? false) ||
        (e.highlights?.toLowerCase().contains(query) ?? false) ||
        (e.challenges?.toLowerCase().contains(query) ?? false) ||
        (e.lessons?.toLowerCase().contains(query) ?? false) ||
        (e.bothering?.toLowerCase().contains(query) ?? false) ||
        (e.tomorrow?.toLowerCase().contains(query) ?? false);
  }).toList();
});
