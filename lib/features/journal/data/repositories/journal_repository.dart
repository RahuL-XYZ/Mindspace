import 'package:hive/hive.dart';
import '../../../../core/database/hive_database.dart';
import '../models/journal_entry.dart';

/// Repository managing local persistence of [JournalEntry] records.
class JournalRepository {
  JournalRepository({Box<JournalEntry>? box})
      : _box = box ?? HiveDatabase.journalBox;

  final Box<JournalEntry> _box;

  List<JournalEntry> getAll() {
    final entries = _box.values.toList();
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  JournalEntry? getById(String id) => _box.get(id);

  Future<void> save(JournalEntry entry) async {
    await _box.put(entry.id, entry);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> clear() async {
    await _box.clear();
  }
}
