import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/day/presentation/widgets/day_actions.dart';
import '../../features/mood/presentation/widgets/mood_checkin_sheet.dart';
import '../theme/app_dimensions.dart';
import '../utils/date_utils.dart';
import 'app_bottom_navigation.dart';

/// Describes a real quick-log action inside [QuickLogOverlay].
@immutable
class QuickLogAction {
  const QuickLogAction({
    required this.id,
    required this.label,
    required this.icon,
    required this.onTrigger,
  });

  final String id;
  final String label;
  final IconData icon;
  final void Function(BuildContext context, WidgetRef ref, DateTime today)
  onTrigger;
}

/// All 9 supported real actions wired directly to existing Mindspace workflows.
final List<QuickLogAction> mindspaceQuickLogActions = [
  QuickLogAction(
    id: 'water',
    label: 'Water',
    icon: Icons.water_drop_rounded,
    onTrigger: (context, ref, today) =>
        logWater(context, ref, AppDateUtils.dayKey(today)),
  ),
  QuickLogAction(
    id: 'mood',
    label: 'Mood',
    icon: Icons.mood_rounded,
    onTrigger: (context, ref, today) =>
        MoodCheckinSheet.show(context, day: today),
  ),
  QuickLogAction(
    id: 'sleep',
    label: 'Sleep',
    icon: Icons.bedtime_rounded,
    onTrigger: (context, ref, today) =>
        context.push('/sleep?day=${AppDateUtils.dayKey(today)}'),
  ),
  QuickLogAction(
    id: 'habit',
    label: 'Habit',
    icon: Icons.check_circle_rounded,
    onTrigger: (context, ref, today) =>
        context.push('/habits?day=${AppDateUtils.dayKey(today)}'),
  ),
  QuickLogAction(
    id: 'task',
    label: 'Task',
    icon: Icons.task_alt_rounded,
    onTrigger: (context, ref, today) =>
        context.push('/track/tasks?day=${AppDateUtils.dayKey(today)}'),
  ),
  QuickLogAction(
    id: 'focus',
    label: 'Focus',
    icon: Icons.timer_rounded,
    onTrigger: (context, ref, today) => context.push('/track/focus-timer'),
  ),
  QuickLogAction(
    id: 'workout',
    label: 'Workout',
    icon: Icons.fitness_center_rounded,
    onTrigger: (context, ref, today) =>
        context.push('/track/workouts?day=${AppDateUtils.dayKey(today)}'),
  ),
  QuickLogAction(
    id: 'expense',
    label: 'Expense',
    icon: Icons.account_balance_wallet_rounded,
    onTrigger: (context, ref, today) => context.push('/track/finance?tab=0'),
  ),
  QuickLogAction(
    id: 'journal',
    label: 'Journal',
    icon: Icons.edit_note_rounded,
    onTrigger: (context, ref, today) =>
        context.push('/journal/daily/new?day=${AppDateUtils.dayKey(today)}'),
  ),
];

/// Floating scrim + spring-animated sheet rendered above [AppBottomNavigation]
/// so ongoing tabs, scroll offsets, and media/focus sessions stay untouched.
class QuickLogOverlay extends ConsumerWidget {
  const QuickLogOverlay({
    super.key,
    required this.animation,
    required this.onDismiss,
    this.actions,
  });

  final Animation<double> animation;
  final VoidCallback onDismiss;
  final List<QuickLogAction>? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = FloatingNavPalette.of(context);
    final items = actions ?? mindspaceQuickLogActions;
    final today = AppDateUtils.dateOnly(DateTime.now());
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    final curvedFade = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    final curvedSpring = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: FadeTransition(
            opacity: curvedFade,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: ColoredBox(color: palette.scrim),
            ),
          ),
        ),
        Positioned(
          left: AppDimensions.lg,
          right: AppDimensions.lg,
          bottom: 88 + bottomPadding,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDimensions.contentMaxWidth - 32,
              ),
              child: FadeTransition(
                opacity: curvedFade,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.14),
                    end: Offset.zero,
                  ).animate(curvedSpring),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.94, end: 1.0)
                        .animate(curvedSpring),
                    alignment: Alignment.bottomCenter,
                    child: Semantics(
                      scopesRoute: true,
                      explicitChildNodes: true,
                      label: 'Quick log actions',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            padding: const EdgeInsets.all(AppDimensions.md),
                            decoration: BoxDecoration(
                              color: palette.sheetSurface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: palette.border),
                              boxShadow: [
                                BoxShadow(
                                  color: palette.shadow,
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Quick log',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: palette.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    Text(
                                      'Jump right in',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: palette.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppDimensions.sm),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    const spacing = 8.0;
                                    final cols = constraints.maxWidth < 260
                                        ? 2
                                        : 3;
                                    final itemWidth =
                                        (constraints.maxWidth -
                                            spacing * (cols - 1)) /
                                        cols;
                                    return Wrap(
                                      spacing: spacing,
                                      runSpacing: spacing,
                                      children: [
                                        for (final action in items)
                                          SizedBox(
                                            width: itemWidth,
                                            child: _QuickLogTile(
                                              action: action,
                                              palette: palette,
                                              onTap: () {
                                                HapticFeedback.lightImpact();
                                                onDismiss();
                                                action.onTrigger(
                                                  context,
                                                  ref,
                                                  today,
                                                );
                                              },
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickLogTile extends StatelessWidget {
  const _QuickLogTile({
    required this.action,
    required this.palette,
    required this.onTap,
  });

  final QuickLogAction action;
  final FloatingNavPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Log ${action.label}',
      child: Material(
        color: palette.tileSurface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppDimensions.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.xs,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.tileBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(action.icon, size: 22, color: palette.active),
                const SizedBox(height: 4),
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
