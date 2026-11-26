import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/date_utils.dart';
import '../data/models/sleep_entry.dart';
import '../data/repositories/sleep_repository.dart';

final sleepRepositoryProvider = Provider<SleepRepository>((ref) {
  return SleepRepository();
});

class SleepNotifier extends Notifier<List<SleepEntry>> {
  static const _uuid = Uuid();

  @override
  List<SleepEntry> build() {
    return ref.watch(sleepRepositoryProvider).getAll();
  }

  Future<SleepEntry> addSleep({
    required DateTime sleepTime,
    required DateTime wakeTime,
    required int quality,
    DateTime? date,
  }) async {
    final entry = SleepEntry(
      id: _uuid.v4(),
      sleepTime: sleepTime,
      wakeTime: wakeTime,
      duration: SleepEntry.calculateDurationHours(sleepTime, wakeTime),
      quality: quality.clamp(1, 5),
      date: AppDateUtils.dateOnly(date ?? wakeTime),
    );
    await ref.read(sleepRepositoryProvider).save(entry);
    state = ref.read(sleepRepositoryProvider).getAll();
    return entry;
  }

  Future<void> saveEntry(SleepEntry entry) async {
    await ref.read(sleepRepositoryProvider).save(entry);
    state = ref.read(sleepRepositoryProvider).getAll();
  }

  Future<void> deleteEntry(String id) async {
    await ref.read(sleepRepositoryProvider).delete(id);
    state = ref.read(sleepRepositoryProvider).getAll();
  }

  void refresh() {
    state = ref.read(sleepRepositoryProvider).getAll();
  }
}

final sleepListProvider = NotifierProvider<SleepNotifier, List<SleepEntry>>(
  SleepNotifier.new,
);

/// Most recent sleep entry for today (or latest logged).
final latestSleepEntryProvider = Provider<SleepEntry?>((ref) {
  final entries = ref.watch(sleepListProvider);
  if (entries.isEmpty) return null;
  final today = AppDateUtils.dateOnly(DateTime.now());
  for (final e in entries) {
    if (AppDateUtils.isSameDay(e.date, today)) return e;
  }
  return entries.first;
});
