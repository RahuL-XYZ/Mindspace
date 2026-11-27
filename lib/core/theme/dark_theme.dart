import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';

/// Independently crafted Dark Theme preserving Mindspace's warm organic identity.
ThemeData buildDarkTheme() {
  const mc = MindspaceColors.dark;

  final colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: mc.primary,
    onPrimary: AppColors.backgroundDark,
    primaryContainer: mc.primarySoft,
    onPrimaryContainer: mc.textPrimary,
    secondary: mc.secondary,
    onSecondary: AppColors.backgroundDark,
    secondaryContainer: mc.secondarySoft,
    onSecondaryContainer: mc.textPrimary,
    tertiary: mc.accentBlue,
    onTertiary: AppColors.backgroundDark,
    error: AppColors.error,
    onError: Colors.white,
    surface: mc.surface,
    onSurface: mc.textPrimary,
    surfaceContainerHighest: mc.surfaceVariant,
    onSurfaceVariant: mc.textSecondary,
    outline: mc.border,
    outlineVariant: mc.border.withValues(alpha: 0.6),
    shadow: mc.shadow,
  );

  final textTheme =
      AppTypography.buildTextTheme(mc.textPrimary, mc.textSecondary);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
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
      fillColor: mc.surfaceVariant,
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
        backgroundColor: mc.primary,
        foregroundColor: AppColors.backgroundDark,
        minimumSize: const Size(0, AppDimensions.buttonHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.xl,
          vertical: AppDimensions.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
        textStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.backgroundDark,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: mc.textPrimary,
        backgroundColor: mc.surfaceVariant,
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
        foregroundColor: mc.primary,
        textStyle: textTheme.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: mc.primary,
      foregroundColor: AppColors.backgroundDark,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: mc.surfaceVariant,
      selectedColor: mc.primary,
      disabledColor: mc.surface,
      side: BorderSide(color: mc.border),
      labelStyle: textTheme.labelMedium?.copyWith(color: mc.textPrimary),
      secondaryLabelStyle:
          textTheme.labelMedium?.copyWith(color: AppColors.backgroundDark),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: mc.primary,
      inactiveTrackColor: mc.surfaceVariant,
      thumbColor: mc.textPrimary,
      overlayColor: mc.primary.withValues(alpha: 0.2),
      valueIndicatorColor: mc.primary,
      valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
        color: AppColors.backgroundDark,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.backgroundDark;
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
      checkColor: WidgetStateProperty.all(AppColors.backgroundDark),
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
      backgroundColor: mc.surfaceElevated,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: mc.textPrimary),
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
        selectedForegroundColor: AppColors.backgroundDark,
        foregroundColor: mc.textSecondary,
        side: BorderSide(color: mc.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
      ),
    ),
  );
}
