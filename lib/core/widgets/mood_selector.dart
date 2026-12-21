import 'package:flutter/material.dart';

import '../../features/mood/data/models/mood_entry.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import 'mood_face_icon.dart';

class MoodSelector extends StatelessWidget {
  const MoodSelector({
    super.key,
    required this.selectedMood,
    required this.onSelected,
    this.monochrome = false,
  });

  final MoodLevel? selectedMood;
  final ValueChanged<MoodLevel> onSelected;
  final bool monochrome;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minimumWidth = (MediaQuery.textScalerOf(context).scale(12) * 4.15)
            .clamp(AppDimensions.minTouchTarget, double.infinity);
        final columns = (constraints.maxWidth / minimumWidth).floor().clamp(
          1,
          5,
        );
        return Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final mood in MoodLevel.values.reversed)
              SizedBox(
                width: (constraints.maxWidth / columns).floorToDouble(),
                child: Semantics(
                  button: true,
                  selected: mood == selectedMood,
                  child: InkWell(
                    onTap: () => onSelected(mood),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    child: AnimatedContainer(
                      duration: AppDimensions.transition(context),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.sm,
                      ),
                      decoration: BoxDecoration(
                        color: mood == selectedMood
                            ? colors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                        border: Border.all(
                          color: mood == selectedMood
                              ? colors.primary
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        children: [
                          MoodFaceIcon(
                            mood: mood,
                            size: AppDimensions.moodIconSize,
                            monochrome: monochrome,
                          ),
                          const SizedBox(height: AppDimensions.xs),
                          Text(
                            mood.label,
                            textAlign: TextAlign.center,
                            style: text.labelSmall?.copyWith(
                              color: mood == selectedMood
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                              fontWeight: mood == selectedMood
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
