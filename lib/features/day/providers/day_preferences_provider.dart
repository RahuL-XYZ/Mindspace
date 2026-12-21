import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/providers/settings_provider.dart';
import '../data/life_day.dart';

enum TodaySection {
  mood('Mood check-in'),
  priorities('Today’s priorities'),
  activity('Essential tracking'),
  suggestions('A moment for you');

  const TodaySection(this.label);
  final String label;
}

enum TodayMetric {
  sleep('Sleep'),
  water('Water'),
  focus('Focus', DayMetric.focus),
  screenTime('Screen time', DayMetric.screenTime),
  energy('Energy', DayMetric.energy),
  activity('Physical activity', DayMetric.activity),
  stress('Stress', DayMetric.stress),
  sunlight('Morning sunlight', DayMetric.sunlight);

  const TodayMetric(this.label, [this.dayMetric]);

  final String label;
  final DayMetric? dayMetric;

  static const limit = 4;
  static const defaults = [sleep, water, focus, screenTime];
}

class DayPreferences {
  const DayPreferences(
    this.sections,
    this.hidden,
    this.disabledQuestions,
    this.metrics,
  );

  final List<TodaySection> sections;
  final Set<String> hidden;
  final Set<String> disabledQuestions;
  final List<TodayMetric> metrics;
}

class DayPreferencesNotifier extends Notifier<DayPreferences> {
  static const _order = 'today_section_order';
  static const _hidden = 'today_hidden_sections';
  static const _questions = 'check_in_disabled_questions';
  static const _metrics = 'today_tracking_metrics';

  @override
  DayPreferences build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final order = prefs.getStringList(_order) ?? [];
    final metrics = prefs.getStringList(_metrics);
    return DayPreferences(
      {
        for (final name in order)
          ...TodaySection.values.where((section) => section.name == name),
        ...TodaySection.values,
      }.toList(),
      (prefs.getStringList(_hidden) ?? []).toSet(),
      (prefs.getStringList(_questions) ?? []).toSet(),
      metrics == null
          ? TodayMetric.defaults
          : [
              for (final metric in TodayMetric.values)
                if (metrics.contains(metric.name)) metric,
            ].take(TodayMetric.limit).toList(),
    );
  }

  Future<void> move(int from, int to) async {
    final order = [...state.sections];
    order.insert(to, order.removeAt(from));
    await _save(_order, order.map((section) => section.name).toList());
  }

  Future<void> setVisible(TodaySection section, bool visible) async {
    final hidden = {...state.hidden}..remove(section.name);
    if (!visible) hidden.add(section.name);
    await _save(_hidden, hidden.toList());
  }

  Future<void> setQuestion(String key, bool enabled) async {
    final questions = {...state.disabledQuestions}..remove(key);
    if (!enabled) questions.add(key);
    await _save(_questions, questions.toList());
  }

  Future<void> setMetric(TodayMetric metric, bool visible) async {
    final selected = {...build().metrics};
    if (visible) {
      if (selected.length >= TodayMetric.limit) return;
      selected.add(metric);
    } else {
      selected.remove(metric);
    }
    await _save(_metrics, selected.map((item) => item.name).toList());
  }

  Future<void> _save(String key, List<String> value) async {
    if (!await ref.read(sharedPreferencesProvider).setStringList(key, value)) {
      throw StateError('Could not save preferences');
    }
    state = build();
  }
}

final dayPreferencesProvider =
    NotifierProvider<DayPreferencesNotifier, DayPreferences>(
      DayPreferencesNotifier.new,
    );
