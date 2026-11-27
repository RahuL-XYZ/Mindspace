import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';

/// Light Theme definition closely matching the reference UI.
ThemeData buildLightTheme() {
  const mc = MindspaceColors.light;

  final colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: mc.primary,
    onPrimary: mc.textPrimary,
    primaryContainer: mc.primarySoft,
    onPrimaryContainer: mc.textPrimary,
    secondary: mc.secondary,
    onSecondary: mc.textPrimary,
    secondaryContainer: mc.secondarySoft,
    onSecondaryContainer: mc.textPrimary,
    tertiary: mc.accentBlue,
    onTertiary: mc.textPrimary,
    error: AppColors.error,
    onError: Colors.white,
    surface: mc.surface,
    onSurface: mc.textPrimary,
    surfaceContainerHighest: mc.surfaceVariant,
    onSurfaceVariant: mc.textSecondary,
    outline: mc.border,
    outlineVariant: mc.border.withValues(alpha: 0.5),
    shadow: mc.shadow,
  );

  final textTheme =
      AppTypography.buildTextTheme(mc.textPrimary, mc.textSecondary);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: mc.background,
    dividerColor: mc.border,
    textTheme: textTheme,
    extensions: const [mc],
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: mc.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      iconTheme: IconThemeData(color: mc.textPrimary),
    ),
    cardTheme: CardThemeData(
      color: mc.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: BorderSide(color: mc.border, width: 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: mc.surface,
      hintStyle: textTheme.bodyMedium?.copyWith(color: mc.textMuted),
      labelStyle: textTheme.labelMedium?.copyWith(color: mc.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        borderSide: BorderSide(color: mc.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        borderSide: BorderSide(color: mc.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        borderSide: BorderSide(color: mc.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        borderSide: const BorderSide(color: AppColors.error, width: 1),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.lg,
        vertical: AppDimensions.md,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: mc.inkButton,
        foregroundColor: mc.inkButtonForeground,
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.xl,
          vertical: AppDimensions.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: mc.textPrimary,
        backgroundColor: mc.surface,
        side: BorderSide(color: mc.border, width: 1),
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.xl,
          vertical: AppDimensions.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: mc.textPrimary,
        textStyle: textTheme.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: mc.inkButton,
      foregroundColor: mc.inkButtonForeground,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: mc.surface,
      selectedColor: mc.primary,
      disabledColor: mc.surfaceVariant,
      side: BorderSide(color: mc.border),
      labelStyle: textTheme.labelMedium?.copyWith(color: mc.textPrimary),
      secondaryLabelStyle:
          textTheme.labelMedium?.copyWith(color: mc.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: mc.primary,
      inactiveTrackColor: mc.surfaceVariant,
      thumbColor: mc.inkButton,
      overlayColor: mc.primary.withValues(alpha: 0.2),
      valueIndicatorColor: mc.inkButton,
      valueIndicatorTextStyle:
          textTheme.labelMedium?.copyWith(color: mc.inkButtonForeground),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return mc.inkButtonForeground;
        return mc.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return mc.primary;
        return mc.surfaceVariant;
      }),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return mc.primary;
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(mc.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusCommon),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: mc.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: mc.surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: mc.border,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: mc.inkButton,
      contentTextStyle:
          textTheme.bodyMedium?.copyWith(color: mc.inkButtonForeground),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: mc.border,
      thickness: 1,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: mc.surfaceVariant,
        selectedBackgroundColor: mc.primary,
        selectedForegroundColor: mc.textPrimary,
        foregroundColor: mc.textSecondary,
        side: BorderSide(color: mc.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
      ),
    ),
  );
}
