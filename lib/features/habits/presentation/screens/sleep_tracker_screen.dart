import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/adaptive_card_grid.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../wellness/data/wellness_models.dart';
import '../../../wellness/providers/wellness_provider.dart';
import '../../data/models/sleep_entry.dart';
import '../../providers/sleep_provider.dart';

/// Sleep Tracker screen with entry form, trends chart, mood comparison, and history.
class SleepTrackerScreen extends ConsumerStatefulWidget {
  const SleepTrackerScreen({super.key, this.day, this.entryId});

  final DateTime? day;
  final String? entryId;

  @override
  ConsumerState<SleepTrackerScreen> createState() => _SleepTrackerScreenState();
}

class _SleepTrackerScreenState extends ConsumerState<SleepTrackerScreen> {
  TimeOfDay _sleepTime = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wakeTime = const TimeOfDay(hour: 7, minute: 0);
  int _quality = 4;
  int _interruptions = 0;
  bool _saving = false;
  SleepEntry? _editing;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final id = widget.entryId;
    _editing = id == null
        ? null
        : ref.read(sleepRepositoryProvider).getById(id);
    final entry = _editing;
    _day = entry?.date ?? widget.day ?? DateTime.now();
    if (entry != null) {
      _sleepTime = TimeOfDay.fromDateTime(entry.sleepTime);
      _wakeTime = TimeOfDay.fromDateTime(entry.wakeTime);
      _quality = entry.quality;
      final meta = ref.read(wellnessRepositoryProvider).getSleepMetadata(entry.id);
      if (meta != null) _interruptions = meta.interruptions;
    }
  }

  ({DateTime sleep, DateTime wake}) _sleepWindow(DateTime date) {
    DateTime onDay(int day, TimeOfDay time) =>
        DateTime(date.year, date.month, day, time.hour, time.minute);
    final wake = onDay(date.day, _wakeTime);
    var sleep = onDay(date.day, _sleepTime);
    if (!wake.isAfter(sleep)) {
      sleep = onDay(date.day - 1, _sleepTime);
    }
    return (sleep: sleep, wake: wake);
  }

  double get _previewDuration {
    final window = _sleepWindow(_day);
    return SleepEntry.calculateDurationHours(window.sleep, window.wake);
  }

  Future<void> _pickTime({required bool isSleep}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isSleep ? _sleepTime : _wakeTime,
    );
    if (picked != null && mounted) {
      setState(() {
        if (isSleep) {
          _sleepTime = picked;
        } else {
          _wakeTime = picked;
        }
      });
    }
  }

  Future<void> _saveSleep() async {
    if (_saving) return;
    setState(() => _saving = true);
    final window = _sleepWindow(_day);
    var message = 'Sleep log saved.';
    try {
      final notifier = ref.read(sleepListProvider.notifier);
      final editing = _editing;
      if (editing == null) {
        _editing = await notifier.addSleep(
          sleepTime: window.sleep,
          wakeTime: window.wake,
          quality: _quality,
          date: _day,
        );
        if (widget.day == null) _editing = null;
        final saved = _editing;
        if (saved != null) {
          await updateWellness(
            ref,
            (repo) => repo.saveSleepMetadata(
              SleepMetadata(
                sleepEntryId: saved.id,
                interruptions: _interruptions,
              ),
            ),
          );
        }
      } else {
        await notifier.saveEntry(
          editing.copyWith(
            sleepTime: window.sleep,
            wakeTime: window.wake,
            duration: SleepEntry.calculateDurationHours(
              window.sleep,
              window.wake,
            ),
            quality: _quality,
          ),
        );
        await updateWellness(
          ref,
          (repo) => repo.saveSleepMetadata(
            SleepMetadata(
              sleepEntryId: editing.id,
              interruptions: _interruptions,
            ),
          ),
        );
      }
    } catch (_) {
      message = 'Could not save the sleep log. Please try again.';
    }
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(sleepListProvider);
    final moods = ref.watch(moodListProvider);
    final theme = Theme.of(context);

    final moodScoresByDay = <DateTime, List<int>>{};
    for (final mood in moods) {
      moodScoresByDay
          .putIfAbsent(AppDateUtils.dateOnly(mood.createdAt), () => [])
          .add(mood.mood.score);
    }
    final goodSleepMoods = <int>[];
    final shortSleepMoods = <int>[];
    for (final entry in entries) {
      final scores = moodScoresByDay[AppDateUtils.dateOnly(entry.date)];
      if (scores == null) continue;
      final group = entry.duration >= 7 ? goodSleepMoods : shortSleepMoods;
      group.addAll(scores);
    }

    final recent = entries.take(7).toList().reversed.toList();
    final colors = context.mindspaceColors;
    final sleepGoal = ref.watch(wellnessGoalsProvider).sleepTargetHours;
    final sleepSummary = ref.watch(sleepSummaryProvider);

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const MindspaceAppBar(title: 'Sleep Tracker'),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppDimensions.xl),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '7-Day Consistency',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: () => _editSleepGoal(sleepGoal),
                            child: Text(
                              'Goal: ${sleepGoal.toStringAsFixed(1)}h',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      Text(
                        sleepSummary.count == 0
                            ? 'No sleep logged in the last 7 days.'
                            : 'Avg ${sleepSummary.averageHours!.toStringAsFixed(1)} hrs · '
                              '${sleepSummary.nightsMeetingGoal}/${sleepSummary.count} nights met goal',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Log Sleep', style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppDimensions.md),
                      AdaptiveCardGrid(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _pickTime(isSleep: true),
                            icon: const Icon(
                              Icons.nightlight_outlined,
                              size: 18,
                            ),
                            label: Text('Bed: ${_sleepTime.format(context)}'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _pickTime(isSleep: false),
                            icon: const Icon(Icons.wb_sunny_outlined, size: 18),
                            label: Text('Wake: ${_wakeTime.format(context)}'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Duration: ${_previewDuration.toStringAsFixed(1)} hrs',
                            style: theme.textTheme.labelLarge,
                          ),
                          Wrap(
                            children: List.generate(5, (i) {
                              final star = i + 1;
                              return IconButton(
                                tooltip: 'Sleep quality $star out of 5',
                                isSelected: _quality == star,
                                onPressed: () =>
                                    setState(() => _quality = star),
                                icon: Icon(
                                  star <= _quality
                                      ? Icons.star_rounded
                                      : Icons.star_border_rounded,
                                  color: colors.warning,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Interruptions: $_interruptions',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Decrease interruptions',
                            onPressed: _interruptions > 0
                                ? () => setState(() => _interruptions--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          IconButton(
                            tooltip: 'Increase interruptions',
                            onPressed: _interruptions < 50
                                ? () => setState(() => _interruptions++)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _saving ? null : _saveSleep,
                          child: Text(_saving ? 'Saving…' : 'Save Sleep Log'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              if (recent.length >= 2) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sleep Duration Trend',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppDimensions.md),
                        SizedBox(
                          height: 150,
                          child: LineChart(
                            LineChartData(
                              minX: 0,
                              maxX: (recent.length - 1).toDouble(),
                              minY: 0,
                              maxY: 12,
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                horizontalInterval: 3,
                                getDrawingHorizontalLine: (v) => FlLine(
                                  color: theme.dividerColor.withValues(
                                    alpha: 0.4,
                                  ),
                                  strokeWidth: 1,
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 3,
                                    reservedSize: 28,
                                    getTitlesWidget: (v, _) => Text(
                                      '${v.toInt()}h',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, _) {
                                      final idx = v.toInt();
                                      if (idx < 0 || idx >= recent.length) {
                                        return const SizedBox.shrink();
                                      }
                                      final d = recent[idx].date;
                                      return Text(
                                        '${d.month}/${d.day}',
                                        style: theme.textTheme.bodySmall,
                                      );
                                    },
                                  ),
                                ),
                              ),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: [
                                    for (var i = 0; i < recent.length; i++)
                                      FlSpot(i.toDouble(), recent[i].duration),
                                  ],
                                  isCurved: true,
                                  color: colors.accentBlue,
                                  barWidth: 3,
                                  dotData: const FlDotData(show: true),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],
              if (goodSleepMoods.isNotEmpty || shortSleepMoods.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sleep & Mood Comparison',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppDimensions.sm),
                        if (goodSleepMoods.isNotEmpty)
                          Text(
                            'Days with 7+ hrs sleep: avg mood ${(goodSleepMoods.reduce((a, b) => a + b) / goodSleepMoods.length).toStringAsFixed(1)}/5',
                            style: theme.textTheme.bodyMedium,
                          ),
                        if (shortSleepMoods.isNotEmpty)
                          Text(
                            'Days under 7 hrs sleep: avg mood ${(shortSleepMoods.reduce((a, b) => a + b) / shortSleepMoods.length).toStringAsFixed(1)}/5',
                            style: theme.textTheme.bodyMedium,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),
              ],
              Text('Sleep History', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppDimensions.sm),
              if (entries.isEmpty)
                const EmptyState(
                  icon: Icons.bedtime_outlined,
                  title: 'No sleep logs yet',
                  subtitle:
                      'Log your bedtime and wake time above to track sleep.',
                )
              else
                ...entries.map(
                  (e) => Card(
                    margin: const EdgeInsets.only(bottom: AppDimensions.sm),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: context.mindspaceColors.accentBlue
                            .withValues(alpha: 0.15),
                        child: Icon(
                          Icons.bedtime_rounded,
                          color: colors.accentBlue,
                        ),
                      ),
                      title: Text(
                        '${e.duration.toStringAsFixed(1)} hrs • ${'★' * e.quality}',
                      ),
                      subtitle: Text(AppDateUtils.formatShortDate(e.date)),
                      trailing: IconButton(
                        tooltip: 'Delete sleep log',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          final confirmed = await ConfirmDialog.show(
                            context,
                            title: 'Delete sleep log?',
                            message: 'Remove this sleep entry?',
                            confirmLabel: 'Delete',
                            isDestructive: true,
                          );
                          if (confirmed) {
                            await ref
                                .read(sleepListProvider.notifier)
                                .deleteEntry(e.id);
                            await updateWellness(
                              ref,
                              (repo) => repo.deleteSleepMetadata(e.id),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editSleepGoal(double current) async {
    var selected = current;
    final saved = await showDialog<double>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Sleep goal (hours)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${selected.toStringAsFixed(1)} hours',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Slider(
                value: selected.clamp(4.0, 12.0),
                min: 4.0,
                max: 12.0,
                divisions: 16,
                label: '${selected.toStringAsFixed(1)}h',
                onChanged: (value) => setDialogState(() => selected = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, selected),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != null) {
      final goals = ref.read(wellnessGoalsProvider);
      await updateWellness(
        ref,
        (repo) => repo.saveGoals(goals.copyWith(sleepTargetHours: saved)),
      );
    }
  }
}
