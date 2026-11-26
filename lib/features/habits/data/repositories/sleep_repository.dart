import 'package:hive/hive.dart';
import '../../../../core/database/hive_database.dart';
import '../models/sleep_entry.dart';

/// Repository managing local persistence of [SleepEntry] records.
class SleepRepository {
  SleepRepository({Box<SleepEntry>? box})
      : _box = box ?? HiveDatabase.sleepBox;

  final Box<SleepEntry> _box;

  List<SleepEntry> getAll() {
    final entries = _box.values.toList();
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  SleepEntry? getById(String id) => _box.get(id);

  Future<void> save(SleepEntry entry) async {
    await _box.put(entry.id, entry);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> clear() async {
    await _box.clear();
  }
}
