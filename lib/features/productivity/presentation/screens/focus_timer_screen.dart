import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/productivity_models.dart';
import '../../providers/productivity_provider.dart';

class FocusTimerScreen extends ConsumerStatefulWidget {
  const FocusTimerScreen({super.key});

  @override
  ConsumerState<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends ConsumerState<FocusTimerScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final timer = ref.read(activeTimerProvider);
      if (timer.status == TimerStatus.running) {
        final remaining = timer.effectiveRemainingSeconds(DateTime.now());
        if (remaining == 0) {
          ref.read(activeTimerProvider.notifier).completeAndLog();
        } else {
          setState(() {});
        }
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(activeTimerProvider);
    final sessions = ref.watch(focusSessionsProvider);
    final remaining = timer.effectiveRemainingSeconds(DateTime.now());
    final progress = timer.totalSeconds == 0
        ? 0.0
        : (1 - (remaining / timer.totalSeconds)).clamp(0.0, 1.0);
    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    final notifier = ref.read(activeTimerProvider.notifier);

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Focus & detox'),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          SegmentedButton<TimerKind>(
            segments: [
              for (final kind in TimerKind.values)
                ButtonSegment(value: kind, label: Text(kind.label)),
            ],
            selected: {timer.kind},
            onSelectionChanged: timer.status == TimerStatus.running
                ? null
                : (set) => notifier.configure(
                    kind: set.first,
                    label: set.first == TimerKind.focus
                        ? 'Deep focus'
                        : 'Screen-free break',
                    durationMinutes: (timer.totalSeconds / 60).round(),
                  ),
          ),
          const SizedBox(height: AppDimensions.md),
          AppCard(
            child: Column(
              children: [
                Text(
                  timer.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppDimensions.md),
                Text(
                  '$minutes:$seconds',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  switch (timer.status) {
                    TimerStatus.idle => 'Ready',
                    TimerStatus.running => 'Running (survives restart)',
                    TimerStatus.paused => 'Paused',
                    TimerStatus.completed => 'Completed!',
                  },
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                Wrap(
                  spacing: AppDimensions.sm,
                  runSpacing: AppDimensions.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    if (timer.status == TimerStatus.running)
                      FilledButton.icon(
                        onPressed: notifier.pause,
                        icon: const Icon(Icons.pause_rounded),
                        label: const Text('Pause'),
                      )
                    else
                      FilledButton.icon(
                        onPressed: notifier.startOrResume,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          timer.status == TimerStatus.paused
                              ? 'Resume'
                              : 'Start',
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: notifier.reset,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reset'),
                    ),
                    if (timer.status == TimerStatus.running ||
                        timer.status == TimerStatus.paused)
                      TextButton(
                        onPressed: notifier.completeAndLog,
                        child: const Text('Finish now'),
                      ),
                  ],
                ),
                if (timer.status != TimerStatus.running) ...[
                  const SizedBox(height: AppDimensions.md),
                  Wrap(
                    spacing: AppDimensions.sm,
                    children: [
                      for (final preset in [15, 25, 45, 60])
                        ChoiceChip(
                          label: Text('${preset}m'),
                          selected: timer.totalSeconds == preset * 60,
                          onSelected: (_) => notifier.configure(
                            kind: timer.kind,
                            label: timer.label,
                            durationMinutes: preset,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Session history'),
          if (sessions.isEmpty)
            const EmptyState(
              icon: Icons.timer_outlined,
              title: 'No sessions completed',
              subtitle: 'Completed focus and digital detox timers appear here.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < sessions.length; i++) ...[
                    ListTile(
                      leading: Icon(
                        sessions[i].kind == TimerKind.focus
                            ? Icons.center_focus_strong_outlined
                            : Icons.phonelink_off_outlined,
                      ),
                      title: Text(sessions[i].label),
                      subtitle: Text(
                        '${sessions[i].kind.label} · ${sessions[i].dayKey} · '
                        '${DateFormat.jm().format(sessions[i].completedAt)}',
                      ),
                      trailing: Text(
                        '${(sessions[i].durationSeconds / 60).round()}m',
                      ),
                    ),
                    if (i < sessions.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
