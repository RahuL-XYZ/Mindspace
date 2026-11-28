import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/date_utils.dart';
import '../../sync/providers/sync_provider.dart';
import '../data/models/mood_entry.dart';
import '../data/repositories/mood_repository.dart';

final moodRepositoryProvider = Provider<MoodRepository>((ref) {
  return MoodRepository();
});

class MoodNotifier extends Notifier<List<MoodEntry>> {
  static const _uuid = Uuid();

  @override
  List<MoodEntry> build() {
    return ref.watch(moodRepositoryProvider).getAll();
  }

  Future<MoodEntry> addMood({
    required MoodLevel mood,
    List<int> emotionIndices = const [],
    String? note,
    int intensity = 5,
    DateTime? createdAt,
  }) async {
    final entry = MoodEntry(
      id: _uuid.v4(),
      moodIndex: mood.storageIndex,
      emotionIndices: emotionIndices,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      intensity: intensity,
      createdAt: createdAt ?? DateTime.now(),
    );
    await ref.read(moodRepositoryProvider).save(entry);
    state = ref.read(moodRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushMood(entry));
    return entry;
  }

  Future<void> updateMood(MoodEntry entry) async {
    await ref.read(moodRepositoryProvider).save(entry);
    state = ref.read(moodRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushMood(entry));
  }

  Future<void> deleteMood(String id) async {
    await ref.read(moodRepositoryProvider).delete(id);
    state = ref.read(moodRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.deleteMood(id));
  }

  void refresh() {
    state = ref.read(moodRepositoryProvider).getAll();
  }
}

final moodListProvider = NotifierProvider<MoodNotifier, List<MoodEntry>>(
  MoodNotifier.new,
);

/// Latest mood entry recorded today, if any.
final todayLatestMoodProvider = Provider<MoodEntry?>((ref) {
  final entries = ref.watch(moodListProvider);
  final now = DateTime.now();
  for (final entry in entries) {
    if (AppDateUtils.isSameDay(entry.createdAt, now)) {
      return entry;
    }
  }
  return null;
});
