import 'package:flutter/material.dart';
import '../../features/mood/data/models/mood_entry.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import 'mood_face_icon.dart';

/// Reusable 5-option mood selector using the reference's expressive circular mood faces.
class MoodSelector extends StatelessWidget {
  const MoodSelector({
    super.key,
    required this.selectedMood,
    required this.onSelected,
  });

  final MoodLevel? selectedMood;
  final ValueChanged<MoodLevel> onSelected;

  static const List<MoodLevel> _ordered = [
    MoodLevel.great,
    MoodLevel.good,
    MoodLevel.okay,
    MoodLevel.low,
    MoodLevel.anxious,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: _ordered.map((mood) {
        final isSelected = selectedMood == mood;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              onTap: () => onSelected(mood),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.sm + 2,
                  horizontal: 2,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? mood.color.withValues(alpha: 0.16)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: isSelected ? mood.color : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: isSelected ? 1.08 : 1.0,
                      duration: const Duration(milliseconds: 200),
                      child: MoodFaceIcon(
                        mood: mood,
                        size: 42,
                        isSelected: isSelected,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.xs + 2),
                    Text(
                      mood.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? colors.textPrimary
                            : colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
