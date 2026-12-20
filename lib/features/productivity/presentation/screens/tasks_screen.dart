import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/productivity_models.dart';
import '../../providers/productivity_provider.dart';

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final allTasks = ref.watch(tasksProvider);
    final scheduled = allTasks.where((t) => t.isScheduledOn(date)).toList();
    final other = allTasks.where((t) => !t.isScheduledOn(date)).toList();

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Tasks'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _AddTaskSheet(dayKey: key),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New task'),
      ),
      body: ListView(
        padding: AppDimensions.pagePadding.copyWith(bottom: 96),
        children: [
          SectionHeader(title: 'Scheduled · ${AppDateUtils.formatShortDate(date)}'),
          if (scheduled.isEmpty)
            const EmptyState(
              icon: Icons.task_alt_outlined,
              title: 'No tasks for this day',
              subtitle:
                  'Add one-off or recurring tasks with optional subtasks.',
            )
          else
            for (final task in scheduled)
              _TaskCard(task: task, dayKey: key),
          if (other.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.lg),
            const SectionHeader(title: 'Other tasks'),
            for (final task in other)
              _TaskCard(task: task, dayKey: task.dueDayKey),
          ],
        ],
      ),
    );
  }
}

class _TaskCard extends ConsumerWidget {
  const _TaskCard({required this.task, required this.dayKey});

  final TaskItem task;
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = task.isCompletedOn(dayKey);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.sm,
          vertical: AppDimensions.xs,
        ),
        child: Column(
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: done,
              onChanged: (_) => updateProductivity(
                ref,
                (repo) => repo.saveTask(task.toggleCompletionForDay(dayKey)),
              ),
              title: Text(
                task.title,
                style: TextStyle(
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Text(
                '${task.recurrence.label} · ${task.priority.label} priority'
                '${task.subtasks.isEmpty ? '' : ' · ${task.subtasks.where((s) => s.completed).length}/${task.subtasks.length} subtasks'}',
              ),
              secondary: IconButton(
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => updateProductivity(
                  ref,
                  (repo) => repo.deleteTask(task.id),
                ),
              ),
            ),
            for (final subtask in task.subtasks)
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: subtask.completed,
                  title: Text(subtask.title),
                  onChanged: (_) {
                    final nextSubs = [
                      for (final s in task.subtasks)
                        s.id == subtask.id
                            ? s.copyWith(completed: !s.completed)
                            : s,
                    ];
                    updateProductivity(
                      ref,
                      (repo) => repo.saveTask(task.copyWith(subtasks: nextSubs)),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddTaskSheet extends ConsumerStatefulWidget {
  const _AddTaskSheet({required this.dayKey});
  final String dayKey;

  @override
  ConsumerState<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends ConsumerState<_AddTaskSheet> {
  final _titleCtrl = TextEditingController();
  final _subtasksCtrl = TextEditingController();
  TaskRecurrence _recurrence = TaskRecurrence.none;
  TaskPriority _priority = TaskPriority.medium;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtasksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.lg,
        0,
        AppDimensions.lg,
        bottom + AppDimensions.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New task', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Task title'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _subtasksCtrl,
              decoration: const InputDecoration(
                labelText: 'Subtasks (comma-separated, optional)',
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Wrap(
              spacing: AppDimensions.sm,
              children: [
                for (final r in TaskRecurrence.values)
                  ChoiceChip(
                    label: Text(r.label),
                    selected: r == _recurrence,
                    onSelected: (_) => setState(() => _recurrence = r),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            SegmentedButton<TaskPriority>(
              segments: [
                for (final p in TaskPriority.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {_priority},
              onSelectionChanged: (set) =>
                  setState(() => _priority = set.first),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppDimensions.md),
            FilledButton(
              onPressed: _submit,
              child: const Text('Save task'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter a task title.');
      return;
    }
    final subtasks = _subtasksCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => TaskSubtask(id: const Uuid().v4(), title: s))
        .toList();
    setState(() => _error = null);
    try {
      await updateProductivity(
        ref,
        (repo) => repo.saveTask(
          TaskItem(
            id: const Uuid().v4(),
            title: title,
            dueDayKey: widget.dayKey,
            priority: _priority,
            recurrence: _recurrence,
            subtasks: subtasks,
            createdAt: DateTime.now(),
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save task.');
    }
  }
}
