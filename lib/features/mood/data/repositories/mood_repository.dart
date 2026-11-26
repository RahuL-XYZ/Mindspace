import 'package:hive/hive.dart';
import '../../../../core/database/hive_database.dart';
import '../models/mood_entry.dart';

/// Repository managing local persistence of [MoodEntry] records.
class MoodRepository {
  MoodRepository({Box<MoodEntry>? box}) : _box = box ?? HiveDatabase.moodBox;

  final Box<MoodEntry> _box;

  List<MoodEntry> getAll() {
    final entries = _box.values.toList();
    entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return entries;
  }

  MoodEntry? getById(String id) => _box.get(id);

  Future<void> save(MoodEntry entry) async {
    await _box.put(entry.id, entry);
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  Future<void> clear() async {
    await _box.clear();
  }
}
