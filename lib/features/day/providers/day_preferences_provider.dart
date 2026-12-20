import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/providers/settings_provider.dart';

enum TodaySection {
  mood('Mood check-in'),
  activity('Daily activity'),
  routines('Daily routines'),
  priorities('Top priorities'),
  categories('Life categories'),
  quickActions('Quick actions'),
  affirmation('Daily affirmation'),
  moodTrend('Mood trend'),
  suggestions('Suggestions');

  const TodaySection(this.label);
  final String label;
}

class DayPreferences {
  const DayPreferences(this.sections, this.hidden, this.disabledQuestions);

  final List<TodaySection> sections;
  final Set<String> hidden;
  final Set<String> disabledQuestions;
}

class DayPreferencesNotifier extends Notifier<DayPreferences> {
  static const _order = 'today_section_order';
  static const _hidden = 'today_hidden_sections';
  static const _questions = 'check_in_disabled_questions';

  @override
  DayPreferences build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final order = prefs.getStringList(_order) ?? [];
    return DayPreferences(
      {
        for (final name in order)
          ...TodaySection.values.where((section) => section.name == name),
        ...TodaySection.values,
      }.toList(),
      (prefs.getStringList(_hidden) ?? []).toSet(),
      (prefs.getStringList(_questions) ?? []).toSet(),
    );
  }

  Future<void> move(int from, int to) async {
    final order = [...state.sections];
    if (to > from) to--;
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
