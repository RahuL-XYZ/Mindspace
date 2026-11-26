import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';

/// Centralized surface, gradient, and shadow decorations matching the reference UI.
abstract final class AppDecorations {
  static BoxDecoration card(
    MindspaceColors colors, {
    double radius = AppDimensions.radiusLg,
    Color? color,
    bool withShadow = true,
    bool withBorder = true,
  }) {
    return BoxDecoration(
      color: color ?? colors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: withBorder ? Border.all(color: colors.border, width: 1) : null,
      boxShadow: withShadow
          ? [
              BoxShadow(
                color: colors.shadow,
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    );
  }

  static BoxDecoration innerCard(
    MindspaceColors colors, {
    double radius = AppDimensions.radiusMd,
    Color? color,
  }) {
    return BoxDecoration(
      color: color ?? colors.surfaceVariant,
      borderRadius: BorderRadius.circular(radius),
    );
  }

  static BoxDecoration limeGradientCard(
    MindspaceColors colors, {
    double radius = AppDimensions.radiusLg,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [colors.limeCardStart, colors.limeCardEnd],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: colors.border.withValues(alpha: 0.6), width: 1),
      boxShadow: [
        BoxShadow(
          color: colors.shadow,
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  static BoxDecoration screenBackdrop(MindspaceColors colors) {
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [
          colors.background,
          colors.backgroundTint,
          colors.background,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }
}
