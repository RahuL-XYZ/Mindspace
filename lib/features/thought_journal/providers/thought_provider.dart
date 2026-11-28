import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart';
import '../../sync/providers/sync_provider.dart';
import '../data/models/thought_entry.dart';
import '../data/repositories/thought_repository.dart';

final thoughtRepositoryProvider = Provider<ThoughtRepository>((ref) {
  return ThoughtRepository();
});

class ThoughtNotifier extends Notifier<List<ThoughtEntry>> {
  @override
  List<ThoughtEntry> build() {
    return ref.watch(thoughtRepositoryProvider).getAll();
  }

  Future<void> saveThought(ThoughtEntry entry) async {
    await ref.read(thoughtRepositoryProvider).save(entry);
    state = ref.read(thoughtRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.pushThought(entry));
  }

  Future<void> deleteThought(String id) async {
    await ref.read(thoughtRepositoryProvider).delete(id);
    state = ref.read(thoughtRepositoryProvider).getAll();
    ref
        .read(syncControllerProvider.notifier)
        .runInBackground((s) => s.deleteThought(id));
  }

  void refresh() {
    state = ref.read(thoughtRepositoryProvider).getAll();
  }
}

final thoughtListProvider =
    NotifierProvider<ThoughtNotifier, List<ThoughtEntry>>(
  ThoughtNotifier.new,
);

/// Number of thought entries recorded today.
final todayThoughtCountProvider = Provider<int>((ref) {
  final thoughts = ref.watch(thoughtListProvider);
  final now = DateTime.now();
  return thoughts.where((t) => AppDateUtils.isSameDay(t.createdAt, now)).length;
});

/// Filter state for Thought Journal list screen.
class ThoughtFilterState {
  const ThoughtFilterState({
    this.query = '',
    this.trigger,
    this.emotion,
    this.onlyReframed = false,
  });

  final String query;
  final TriggerCategory? trigger;
  final ThoughtEmotion? emotion;
  final bool onlyReframed;

  ThoughtFilterState copyWith({
    String? query,
    TriggerCategory? Function()? trigger,
    ThoughtEmotion? Function()? emotion,
    bool? onlyReframed,
  }) {
    return ThoughtFilterState(
      query: query ?? this.query,
      trigger: trigger != null ? trigger() : this.trigger,
      emotion: emotion != null ? emotion() : this.emotion,
      onlyReframed: onlyReframed ?? this.onlyReframed,
    );
  }
}

class ThoughtFilterNotifier extends Notifier<ThoughtFilterState> {
  @override
  ThoughtFilterState build() => const ThoughtFilterState();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setTrigger(TriggerCategory? trigger) =>
      state = state.copyWith(trigger: () => trigger);

  void setEmotion(ThoughtEmotion? emotion) =>
      state = state.copyWith(emotion: () => emotion);

  void setOnlyReframed(bool value) =>
      state = state.copyWith(onlyReframed: value);

  void reset() => state = const ThoughtFilterState();
}

final thoughtFilterProvider =
    NotifierProvider<ThoughtFilterNotifier, ThoughtFilterState>(
  ThoughtFilterNotifier.new,
);

final filteredThoughtsProvider = Provider<List<ThoughtEntry>>((ref) {
  final all = ref.watch(thoughtListProvider);
  final filter = ref.watch(thoughtFilterProvider);
  final q = filter.query.trim().toLowerCase();

  return all.where((entry) {
    if (filter.trigger != null && entry.trigger != filter.trigger) {
      return false;
    }
    if (filter.emotion != null && entry.emotion != filter.emotion) {
      return false;
    }
    if (filter.onlyReframed && !entry.hasReflection) {
      return false;
    }
    if (q.isNotEmpty) {
      final inTitle = entry.title.toLowerCase().contains(q);
      final inThought = entry.thought.toLowerCase().contains(q);
      final inBalanced =
          entry.balancedThought?.toLowerCase().contains(q) ?? false;
      final inNotes = entry.notes?.toLowerCase().contains(q) ?? false;
      if (!inTitle && !inThought && !inBalanced && !inNotes) {
        return false;
      }
    }
    return true;
  }).toList();
});
