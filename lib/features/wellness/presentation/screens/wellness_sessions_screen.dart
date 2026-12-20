import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/wellness_models.dart';
import '../../providers/wellness_provider.dart';

class WellnessSessionsScreen extends ConsumerWidget {
  const WellnessSessionsScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final allSessions = ref.watch(wellnessSessionsProvider);
    final todaySessions = ref.watch(wellnessSessionsForDayProvider(key));
    final goalMin = ref.watch(wellnessGoalsProvider).meditationTargetMinutes;
    final todayMin =
        todaySessions.fold<int>(0, (sum, s) => sum + s.durationSeconds) / 60.0;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: MindspaceAppBar(
        title: 'Meditation & sound history',
        actions: [
          IconButton(
            tooltip: 'Daily goal',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _editGoal(context, ref, goalMin),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _LogSessionSheet(dayKey: key),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log session'),
      ),
      body: ListView(
        padding: AppDimensions.pagePadding.copyWith(bottom: 96),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateUtils.formatShortDate(date),
                  style: text.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  todaySessions.isEmpty
                      ? 'No sessions yet'
                      : '${todayMin.toStringAsFixed(0)} min today',
                  style: text.headlineMedium,
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'Goal: $goalMin min / day',
                  style: text.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                LinearProgressIndicator(
                  value: (todayMin / goalMin).clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Session history'),
          if (allSessions.isEmpty)
            const EmptyState(
              icon: Icons.self_improvement_outlined,
              title: 'No sessions recorded',
              subtitle:
                  'Log meditation, breathing, grounding, or soundscape listening sessions.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < allSessions.length; i++) ...[
                    ListTile(
                      leading: Icon(_iconFor(allSessions[i].type)),
                      title: Text(allSessions[i].title),
                      subtitle: Text(
                        '${allSessions[i].type.label} · '
                        '${allSessions[i].dayKey} · '
                        '${DateFormat.jm().format(allSessions[i].recordedAt)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_formatDuration(allSessions[i].durationSeconds)),
                          IconButton(
                            tooltip: 'Delete session',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => updateWellness(
                              ref,
                              (repo) => repo.deleteSession(allSessions[i].id),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < allSessions.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconFor(WellnessSessionType type) => switch (type) {
    WellnessSessionType.breathing => Icons.air_rounded,
    WellnessSessionType.grounding => Icons.spa_outlined,
    WellnessSessionType.pause => Icons.pause_circle_outline,
    WellnessSessionType.reframe => Icons.psychology_outlined,
    WellnessSessionType.meditation => Icons.self_improvement_outlined,
    WellnessSessionType.soundscape => Icons.graphic_eq_rounded,
  };

  String _formatDuration(int seconds) {
    final min = seconds ~/ 60;
    final rem = seconds % 60;
    if (min == 0) return '${rem}s';
    return rem == 0 ? '${min}m' : '${min}m ${rem}s';
  }

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final controller = TextEditingController(text: '$current');
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Daily meditation goal (min)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 1 && parsed <= 240) {
                Navigator.pop(dialogContext, parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) {
      final goals = ref.read(wellnessGoalsProvider);
      await updateWellness(
        ref,
        (repo) =>
            repo.saveGoals(goals.copyWith(meditationTargetMinutes: value)),
      );
    }
  }
}

class _LogSessionSheet extends ConsumerStatefulWidget {
  const _LogSessionSheet({required this.dayKey});
  final String dayKey;

  @override
  ConsumerState<_LogSessionSheet> createState() => _LogSessionSheetState();
}

class _LogSessionSheetState extends ConsumerState<_LogSessionSheet> {
  WellnessSessionType _type = WellnessSessionType.meditation;
  final _titleCtrl = TextEditingController(text: 'Mindful meditation');
  final _minutesCtrl = TextEditingController(text: '10');
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _minutesCtrl.dispose();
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
            Text('Log session', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppDimensions.md),
            Wrap(
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.xs,
              children: [
                for (final type in WellnessSessionType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: type == _type,
                    onSelected: (_) => setState(() {
                      _type = type;
                      _titleCtrl.text = type.label;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Session title'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _minutesCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Minutes'),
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
              child: const Text('Save session'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final min = int.tryParse(_minutesCtrl.text.trim());
    if (title.isEmpty) {
      setState(() => _error = 'Enter a session title.');
      return;
    }
    if (min == null || min < 1 || min > 1440) {
      setState(() => _error = 'Enter duration between 1 and 1,440 minutes.');
      return;
    }
    setState(() => _error = null);
    try {
      await updateWellness(
        ref,
        (repo) => repo.saveSession(
          WellnessSession(
            id: const Uuid().v4(),
            dayKey: widget.dayKey,
            type: _type,
            title: title,
            durationSeconds: min * 60,
            recordedAt: DateTime.now(),
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save session.');
    }
  }
}
