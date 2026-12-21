import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static final light = _build(Brightness.light, MindspaceColors.light);
  static final dark = _build(Brightness.dark, MindspaceColors.dark);

  static ThemeData _build(Brightness brightness, MindspaceColors colors) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.primarySoft,
      onPrimaryContainer: colors.textPrimary,
      secondary: colors.secondary,
      onSecondary: colors.onSecondary,
      secondaryContainer: colors.primarySoft,
      onSecondaryContainer: colors.textPrimary,
      tertiary: colors.secondary,
      onTertiary: colors.onSecondary,
      tertiaryContainer: colors.secondarySoft,
      onTertiaryContainer: colors.textPrimary,
      error: colors.error,
      onError: colors.onError,
      surface: colors.surface,
      surfaceContainer: colors.surfaceElevated,
      surfaceContainerHighest: colors.surfaceElevated,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.textSecondary,
      outlineVariant: colors.border,
    );
    final text = AppTypography.buildTextTheme(
      colors.textPrimary,
      colors.textSecondary,
    );
    final inputShape = BorderRadius.circular(AppDimensions.radiusMd);
    final buttonShape = RoundedRectangleBorder(borderRadius: inputShape);
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
    );
    const buttonSize = Size(0, AppDimensions.buttonHeight);
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppDimensions.lg,
      vertical: AppDimensions.sm,
    );
    OutlineInputBorder inputBorder(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: inputShape,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final interactionOverlay = WidgetStateProperty.resolveWith<Color?>((
      states,
    ) {
      if (states.contains(WidgetState.disabled)) return null;
      if (states.contains(WidgetState.focused) ||
          states.contains(WidgetState.pressed)) {
        return colors.primary.withValues(alpha: 0.14);
      }
      if (states.contains(WidgetState.hovered)) {
        return colors.primary.withValues(alpha: 0.08);
      }
      return null;
    });

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [colors],
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFallback,
      textTheme: text,
      scaffoldBackgroundColor: colors.background,
      dividerColor: colors.border,
      disabledColor: colors.textDisabled,
      focusColor: colors.primary.withValues(alpha: 0.14),
      hoverColor: colors.primary.withValues(alpha: 0.08),
      splashColor: colors.primary.withValues(alpha: 0.14),
      iconTheme: IconThemeData(
        size: AppDimensions.iconMd,
        color: colors.textSecondary,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size.square(AppDimensions.minTouchTarget),
          ),
          overlayColor: interactionOverlay,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.primary.withValues(alpha: 0.22),
        linearMinHeight: AppDimensions.progressHeight,
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        stopIndicatorRadius: 0,
        trackGap: 0,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        scrolledUnderElevation: AppDimensions.flatElevation,
        centerTitle: false,
        titleTextStyle: text.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: AppDimensions.flatElevation,
        margin: EdgeInsets.zero,
        shape: cardShape,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surface,
        hintStyle: text.bodyMedium?.copyWith(color: colors.textSecondary),
        border: inputBorder(colors.border),
        enabledBorder: inputBorder(colors.textSecondary),
        focusedBorder: inputBorder(colors.primary, AppDimensions.focusStroke),
        errorBorder: inputBorder(colors.error),
        focusedErrorBorder: inputBorder(
          colors.error,
          AppDimensions.focusStroke,
        ),
        contentPadding: const EdgeInsets.all(AppDimensions.lg),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          disabledForegroundColor: colors.textDisabled,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: buttonSize,
          disabledForegroundColor: colors.textDisabled,
          padding: buttonPadding,
          side: BorderSide(color: colors.textSecondary),
          shape: buttonShape,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          disabledForegroundColor: colors.textDisabled,
          minimumSize: const Size(
            AppDimensions.minTouchTarget,
            AppDimensions.minTouchTarget,
          ),
          textStyle: text.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: AppDimensions.flatElevation,
        shape: cardShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surface,
        selectedColor: colors.primarySoft,
        checkmarkColor: colors.primary,
        labelStyle: text.labelMedium?.copyWith(color: colors.textPrimary),
        secondaryLabelStyle: text.labelMedium?.copyWith(
          color: colors.textPrimary,
        ),
        shape: const StadiumBorder(),
        side: BorderSide(color: colors.border),
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colors.primary,
        inactiveTrackColor: colors.surfaceElevated,
        thumbColor: colors.primary,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: cardShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: colors.textSecondary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusXl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.textPrimary,
        contentTextStyle: text.bodyMedium?.copyWith(color: colors.surface),
        behavior: SnackBarBehavior.floating,
        shape: buttonShape,
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
    );
  }
}
