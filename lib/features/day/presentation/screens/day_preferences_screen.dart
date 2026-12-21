import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../data/life_day.dart';
import '../../providers/day_preferences_provider.dart';
import '../widgets/day_actions.dart';
import 'check_in_screen.dart';

class DayPreferencesScreen extends ConsumerWidget {
  const DayPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(dayPreferencesProvider);
    final actions = ref.read(dayPreferencesProvider.notifier);
    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Daily preferences'),
      body: ReorderableListView(
        padding: AppDimensions.pagePadding,
        buildDefaultDragHandles: false,
        header: Text(
          'Today sections',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        onReorderItem: (from, to) =>
            saveTrackingChange(context, () => actions.move(from, to)),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppDimensions.xxl),
            Text(
              'Essential tracking',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Text('Choose up to four metrics for Today.'),
            for (final metric in TodayMetric.values)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(metric.label),
                value: preferences.metrics.contains(metric),
                onChanged:
                    preferences.metrics.contains(metric) ||
                        preferences.metrics.length < TodayMetric.limit
                    ? (visible) => saveTrackingChange(
                        context,
                        () => actions.setMetric(metric, visible!),
                      )
                    : null,
              ),
            const SizedBox(height: AppDimensions.xxl),
            Text(
              'Daily routines',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final period in CheckInPeriod.values)
              ExpansionTile(
                title: Text(period.label),
                children: [
                  for (final question in CheckInQuestion.forPeriod(period))
                    SwitchListTile(
                      title: Text(question.label),
                      value: !preferences.disabledQuestions.contains(
                        '${period.name}.${question.name}',
                      ),
                      onChanged: (enabled) => saveTrackingChange(
                        context,
                        () => actions.setQuestion(
                          '${period.name}.${question.name}',
                          enabled,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
        children: [
          for (final (index, section) in preferences.sections.indexed)
            ListTile(
              key: ValueKey(section),
              title: Text(section.label),
              leading: ReorderableDragStartListener(
                index: index,
                child: const Tooltip(
                  message: 'Drag to reorder',
                  child: Icon(Icons.drag_handle),
                ),
              ),
              trailing: Switch(
                value: !preferences.hidden.contains(section.name),
                onChanged: (visible) => saveTrackingChange(
                  context,
                  () => actions.setVisible(section, visible),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
