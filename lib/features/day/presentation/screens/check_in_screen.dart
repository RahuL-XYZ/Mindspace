import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../mood/presentation/widgets/mood_checkin_sheet.dart';
import '../../data/life_day.dart';
import '../../providers/day_preferences_provider.dart';
import '../../providers/day_tracking_provider.dart';
import '../../providers/life_day_provider.dart';
import '../widgets/day_actions.dart';
import '../widgets/priority_list.dart';

enum CheckInQuestion {
  sleep('Sleep duration and quality'),
  mood('Mood'),
  energy('Energy'),
  water('Morning hydration'),
  sunlight('Morning sunlight'),
  intention('Daily intention'),
  priorities('Today’s priorities'),
  habits('Planned habits'),
  review('Habit review'),
  tasks('Completed priorities'),
  stress('Stress'),
  screenTime('Screen time'),
  gratitude('Gratitude'),
  achievements('Achievements'),
  challenges('Challenges'),
  lessons('Lessons learned'),
  tomorrow('Tomorrow’s priorities');

  const CheckInQuestion(this.label);
  final String label;

  static List<CheckInQuestion> forPeriod(CheckInPeriod period) =>
      period == CheckInPeriod.morning
      ? [sleep, mood, energy, water, sunlight, intention, priorities, habits]
      : [
          review,
          tasks,
          mood,
          stress,
          screenTime,
          gratitude,
          achievements,
          challenges,
          lessons,
          tomorrow,
        ];
}

class CheckInScreen extends ConsumerWidget {
  const CheckInScreen({super.key, required this.date, required this.period});

  final DateTime date;
  final CheckInPeriod period;

  String get _key => AppDateUtils.dayKey(date);

  Future<bool> _write(
    BuildContext context,
    WidgetRef ref,
    CheckInDraft Function(CheckInDraft) edit,
  ) => saveTrackingChange(
    context,
    () => editLifeDay(
      ref,
      _key,
      (day) => day.copyWith(
        checkIns: {...day.checkIns, period: edit(day.checkIn(period))},
      ),
    ),
  );

  Future<void> _toggleSkip(
    BuildContext context,
    WidgetRef ref,
    CheckInQuestion question,
  ) async {
    await _write(context, ref, (draft) {
      final skipped = {...draft.skipped};
      if (!skipped.remove(question.name)) skipped.add(question.name);
      return CheckInDraft(
        answers: draft.answers,
        skipped: skipped,
        completed: draft.completed,
        opened: true,
      );
    });
  }

  Future<void> _answer(
    BuildContext context,
    WidgetRef ref,
    CheckInQuestion question,
    String? current,
  ) async {
    final answer = await askTrackingValue(
      context,
      label: question.label,
      initial: current ?? '',
      keyboard: TextInputType.multiline,
      clear: current != null,
      validate: (text) => text.isEmpty || text.length > 2000
          ? 'Enter a response up to 2,000 characters.'
          : null,
    );
    if (answer == null || !context.mounted) return;
    await _write(context, ref, (draft) {
      final answers = {...draft.answers};
      if (answer.isEmpty) {
        answers.remove(question.name);
      } else {
        answers[question.name] = answer;
      }
      return CheckInDraft(
        answers: answers,
        skipped: draft.skipped,
        completed: draft.completed,
        opened: true,
      );
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(lifeDayProvider(_key));
    final draft = record.checkIn(period);
    final disabled = ref.watch(dayPreferencesProvider).disabledQuestions;
    final records = ref.watch(dayRecordsProvider(_key));
    final totals = ref.watch(habitProgressProvider).totals(date);
    return Scaffold(
      appBar: MindspaceAppBar(
        title: period.label,
        actions: [
          IconButton(
            tooltip: 'Customize questions',
            onPressed: () => context.push('/profile/daily'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          Text(
            AppDateUtils.formatFullDate(date),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text('Answer any questions you like. Changes save as you go.'),
          const SizedBox(height: AppDimensions.lg),
          for (final question in CheckInQuestion.forPeriod(period))
            if (!disabled.contains('${period.name}.${question.name}'))
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(question.label),
                        subtitle: draft.skipped.contains(question.name)
                            ? const Text('Skipped')
                            : null,
                        trailing: IconButton(
                          tooltip: draft.skipped.contains(question.name)
                              ? 'Restore question'
                              : 'Skip question',
                          onPressed: () => _toggleSkip(context, ref, question),
                          icon: Icon(
                            draft.skipped.contains(question.name)
                                ? Icons.undo
                                : Icons.skip_next_outlined,
                          ),
                        ),
                      ),
                      if (!draft.skipped.contains(question.name))
                        switch (question) {
                          CheckInQuestion.sleep => OutlinedButton(
                            onPressed: () => context.push('/sleep?day=$_key'),
                            child: Text(
                              records.sleep.isEmpty
                                  ? 'Log sleep'
                                  : '${records.sleep.first.duration} h · Quality ${records.sleep.first.quality}/5',
                            ),
                          ),
                          CheckInQuestion.mood => OutlinedButton(
                            onPressed: () =>
                                MoodCheckinSheet.show(context, day: date),
                            child: Text(
                              records.moods.firstOrNull?.mood.label ??
                                  'Log mood',
                            ),
                          ),
                          CheckInQuestion.water => OutlinedButton(
                            onPressed: () => logWater(context, ref, _key),
                            child: Text(
                              record.waterMl == null
                                  ? 'Log water'
                                  : '${record.waterMl} mL recorded',
                            ),
                          ),
                          CheckInQuestion.priorities ||
                          CheckInQuestion.tasks => PriorityList(day: _key),
                          CheckInQuestion.tomorrow => PriorityList(
                            day: AppDateUtils.dayKey(
                              AppDateUtils.addDays(date, 1),
                            ),
                            title: 'Plan the next day',
                          ),
                          CheckInQuestion.habits ||
                          CheckInQuestion.review => OutlinedButton(
                            onPressed: () => context.push('/habits?day=$_key'),
                            child: Text(
                              '${totals.completed} of ${totals.eligible} complete',
                            ),
                          ),
                          CheckInQuestion.energy => _metricButton(
                            context,
                            ref,
                            record,
                            DayMetric.energy,
                          ),
                          CheckInQuestion.stress => _metricButton(
                            context,
                            ref,
                            record,
                            DayMetric.stress,
                          ),
                          CheckInQuestion.sunlight => _metricButton(
                            context,
                            ref,
                            record,
                            DayMetric.sunlight,
                          ),
                          CheckInQuestion.screenTime => _metricButton(
                            context,
                            ref,
                            record,
                            DayMetric.screenTime,
                          ),
                          _ => OutlinedButton(
                            onPressed: () => _answer(
                              context,
                              ref,
                              question,
                              draft.answers[question.name],
                            ),
                            child: Text(
                              draft.answers[question.name] ?? 'Add response',
                            ),
                          ),
                        },
                    ],
                  ),
                ),
              ),
          if (!draft.completed)
            OutlinedButton(
              onPressed: () => _finish(context, ref, complete: false),
              child: const Text('Save draft'),
            ),
          FilledButton(
            onPressed: () => _finish(context, ref, complete: true),
            child: Text(draft.completed ? 'Done' : 'Complete check-in'),
          ),
        ],
      ),
    );
  }

  Future<void> _finish(
    BuildContext context,
    WidgetRef ref, {
    required bool complete,
  }) async {
    final saved = await _write(
      context,
      ref,
      (current) => CheckInDraft(
        answers: current.answers,
        skipped: current.skipped,
        completed: current.completed || complete,
        opened: true,
      ),
    );
    if (!saved || !context.mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Widget _metricButton(
    BuildContext context,
    WidgetRef ref,
    LifeDay record,
    DayMetric metric,
  ) => OutlinedButton(
    onPressed: () => logDayMetric(context, ref, _key, metric),
    child: Text(
      record.metrics[metric] == null
          ? 'Log ${metric.label.toLowerCase()}'
          : '${record.metrics[metric]} ${metric.unit}',
    ),
  );
}
