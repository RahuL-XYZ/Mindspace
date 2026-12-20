import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/wellness_models.dart';
import '../../providers/wellness_provider.dart';

class WorkoutsScreen extends ConsumerWidget {
  const WorkoutsScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final workouts = ref.watch(workoutsProvider);
    final prs = ref.watch(personalRecordsProvider);

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Workouts'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _AddWorkoutSheet(dayKey: key),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log workout'),
      ),
      body: ListView(
        padding: AppDimensions.pagePadding.copyWith(bottom: 96),
        children: [
          if (prs.isNotEmpty) ...[
            const SectionHeader(title: 'Personal records'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < prs.length; i++) ...[
                    ListTile(
                      leading: const Icon(Icons.emoji_events_outlined),
                      title: Text(prs[i].exerciseName),
                      subtitle: Text('Recorded ${prs[i].dayKey}'),
                      trailing: Text(_formatPr(prs[i])),
                    ),
                    if (i < prs.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
          ],
          const SectionHeader(title: 'Workout history'),
          if (workouts.isEmpty)
            const EmptyState(
              icon: Icons.fitness_center_outlined,
              title: 'No workouts logged',
              subtitle:
                  'Record your sessions, sets, and reps to track personal records.',
            )
          else
            for (final workout in workouts)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              workout.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Text('${workout.durationMin} min'),
                          IconButton(
                            tooltip: 'Delete workout',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => updateWellness(
                              ref,
                              (repo) => repo.deleteWorkout(workout.id),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        workout.dayKey,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (workout.exercises.isNotEmpty) ...[
                        const SizedBox(height: AppDimensions.xs),
                        for (final ex in workout.exercises)
                          Text(
                            '• ${ex.name}: ${ex.sets.length} '
                            '${ex.sets.length == 1 ? 'set' : 'sets'}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  String _formatPr(PersonalRecord pr) {
    final parts = <String>[];
    if (pr.bestWeightKg != null) {
      parts.add('${pr.bestWeightKg!.toStringAsFixed(1)} kg');
    }
    if (pr.bestReps != null) {
      parts.add('${pr.bestReps} reps');
    }
    return parts.join(' × ');
  }
}

class _AddWorkoutSheet extends ConsumerStatefulWidget {
  const _AddWorkoutSheet({required this.dayKey});
  final String dayKey;

  @override
  ConsumerState<_AddWorkoutSheet> createState() => _AddWorkoutSheetState();
}

class _AddWorkoutSheetState extends ConsumerState<_AddWorkoutSheet> {
  final _titleCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '45');
  final _exerciseCtrl = TextEditingController();
  final _setsCtrl = TextEditingController(text: '3');
  final _repsCtrl = TextEditingController(text: '10');
  final _weightCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _durationCtrl.dispose();
    _exerciseCtrl.dispose();
    _setsCtrl.dispose();
    _repsCtrl.dispose();
    _weightCtrl.dispose();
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
            Text('Log workout', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Workout title',
                hintText: 'e.g. Upper body strength',
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _durationCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Duration (min)'),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              'Optional exercise',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppDimensions.xs),
            TextField(
              controller: _exerciseCtrl,
              decoration: const InputDecoration(
                labelText: 'Exercise name',
                hintText: 'e.g. Bench press',
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _setsCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Sets'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: _repsCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Reps'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Weight (kg)'),
                  ),
                ),
              ],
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
              child: const Text('Save workout'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final duration = int.tryParse(_durationCtrl.text.trim());
    if (title.isEmpty) {
      setState(() => _error = 'Enter a workout title.');
      return;
    }
    if (duration == null || duration < 1 || duration > 720) {
      setState(() => _error = 'Enter duration between 1 and 720 minutes.');
      return;
    }
    setState(() => _error = null);
    final exName = _exerciseCtrl.text.trim();
    final exercises = <WorkoutExercise>[];
    if (exName.isNotEmpty) {
      final setCount = (int.tryParse(_setsCtrl.text.trim()) ?? 1).clamp(1, 20);
      final reps = int.tryParse(_repsCtrl.text.trim());
      final weight = double.tryParse(_weightCtrl.text.trim());
      exercises.add(
        WorkoutExercise(
          name: exName,
          sets: List.generate(
            setCount,
            (_) => WorkoutSet(reps: reps, weightKg: weight),
          ),
        ),
      );
    }
    try {
      await updateWellness(
        ref,
        (repo) => repo.saveWorkout(
          WorkoutEntry(
            id: const Uuid().v4(),
            dayKey: widget.dayKey,
            title: title,
            durationMin: duration,
            exercises: exercises,
            recordedAt: DateTime.now(),
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save workout.');
    }
  }
}
