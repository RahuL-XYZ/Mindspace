import 'package:hive/hive.dart';
import '../../../../core/database/hive_database.dart';
import '../models/thought_entry.dart';

/// Repository managing local persistence of [ThoughtEntry] records.
class ThoughtRepository {
  ThoughtRepository({Box<ThoughtEntry>? box})
      : _box = box ?? HiveDatabase.thoughtBox;

  final Box<ThoughtEntry> _box;

  List<ThoughtEntry> getAll() {
    final entries = _box.values.toList();
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  ThoughtEntry? getById(String id) => _box.get(id);

  Future<void> save(ThoughtEntry entry) async {
    await _box.put(entry.id, entry);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> clear() async {
    await _box.clear();
  }

  /// Counts occurrences of each [TriggerCategory] across stored entries.
  Map<TriggerCategory, int> triggerCounts() {
    final counts = <TriggerCategory, int>{};
    for (final entry in _box.values) {
      counts.update(entry.trigger, (v) => v + 1, ifAbsent: () => 1);
    }
    return counts;
  }
}
