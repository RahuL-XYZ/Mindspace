import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../providers/soundscapes_provider.dart';

/// Opens the Soundscapes sleep timer bottom sheet.
Future<void> showSleepTimerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const SleepTimerSheet(),
  );
}

class SleepTimerSheet extends ConsumerStatefulWidget {
  const SleepTimerSheet({super.key});

  @override
  ConsumerState<SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends ConsumerState<SleepTimerSheet> {
  late SleepTimerPreset _selectedPreset;
  late int _customMinutes;

  @override
  void initState() {
    super.initState();
    final current = ref.read(soundscapesProvider).sleepTimer;
    _selectedPreset = current.preset;
    _customMinutes = current.customMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppDimensions.xl,
          0,
          AppDimensions.xl,
          AppDimensions.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bedtime_outlined,
                    color: colors.primary,
                    size: AppDimensions.iconMd,
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Text('Sleep Timer', style: text.headlineSmall),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Counts down from activation (including while paused) and gently fades audio out over the final 12 seconds.',
                style: text.bodySmall,
              ),
              if (ref.watch(soundscapesProvider).sleepTimer.isActive) ...[
                const SizedBox(height: AppDimensions.sm),
                Text(
                  'Active timer: ${ref.watch(soundscapesProvider).sleepTimer.displayLabel} remaining',
                  style: text.labelMedium?.copyWith(color: colors.primary),
                ),
              ],
              const SizedBox(height: AppDimensions.lg),
              for (final preset in SleepTimerPreset.values) ...[
                _TimerOptionTile(
                  label: preset.label,
                  selected: _selectedPreset == preset,
                  onTap: () => setState(() => _selectedPreset = preset),
                ),
                const SizedBox(height: AppDimensions.xs),
              ],
              if (_selectedPreset == SleepTimerPreset.custom) ...[
                const SizedBox(height: AppDimensions.sm),
                Container(
                  padding: const EdgeInsets.all(AppDimensions.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Custom duration', style: text.titleSmall),
                          Text(
                            '$_customMinutes min',
                            style: text.titleSmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _customMinutes.toDouble(),
                        min: 5,
                        max: 180,
                        divisions: 35,
                        label: '$_customMinutes min',
                        onChanged: (value) =>
                            setState(() => _customMinutes = value.round()),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppDimensions.lg),
              AppButton(
                label: _selectedPreset == SleepTimerPreset.off
                    ? 'Turn Off Timer'
                    : 'Set Sleep Timer',
                onPressed: () {
                  ref
                      .read(soundscapesProvider.notifier)
                      .setSleepTimer(
                        _selectedPreset,
                        customMinutes: _customMinutes,
                      );
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerOptionTile extends StatelessWidget {
  const _TimerOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primarySoft : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppDimensions.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.lg,
                vertical: AppDimensions.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: text.titleSmall?.copyWith(
                        color: selected ? colors.primary : colors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: AppDimensions.iconMd,
                    color: selected ? colors.primary : colors.textDisabled,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
