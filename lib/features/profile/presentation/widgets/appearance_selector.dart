import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';

class AppearanceSelector extends StatelessWidget {
  const AppearanceSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ThemeMode selected;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    return SegmentedButton<ThemeMode>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.single),
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: colors.primarySoft,
        selectedForegroundColor: colors.primary,
        backgroundColor: colors.surface,
        foregroundColor: colors.textSecondary,
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.xs,
          vertical: AppDimensions.sm,
        ),
        minimumSize: const Size(0, AppDimensions.minTouchTarget),
        textStyle: Theme.of(context).textTheme.labelMedium,
      ),
      segments: [
        for (final (mode, label, icon) in const [
          (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
          (ThemeMode.light, 'Light', Icons.light_mode_outlined),
          (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
        ])
          ButtonSegment(
            value: mode,
            label: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: AppDimensions.transition(context),
                  child: Icon(
                    mode == selected ? Icons.check_rounded : icon,
                    key: ValueKey(mode == selected),
                    size: AppDimensions.iconSm,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(label, textAlign: TextAlign.center),
              ],
            ),
          ),
      ],
    );
  }
}
