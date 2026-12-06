import 'package:flutter/material.dart';

/// Mood swatches use the same fill and dark ink in either theme.
abstract final class AppColors {
  static const secondary = Color(0xFFA47D4B);
  static const moodInk = Color(0xFF202B24);
  static const moodGreat = Color(0xFFABC99D);
  static const moodGood = Color(0xFFDFCD95);
  static const moodOkay = Color(0xFF9CBFC4);
  static const moodLow = Color(0xFFC6A0B5);
  static const moodAnxious = Color(0xFFD69B8E);
}

@immutable
class MindspaceColors extends ThemeExtension<MindspaceColors> {
  const MindspaceColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.secondary,
    required this.secondarySoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.border,
    required this.success,
    required this.warning,
    required this.error,
    required this.onError,
    required this.accentBlue,
    required this.accentCoral,
    required this.accentOchre,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color secondary;
  final Color secondarySoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color border;
  final Color success;
  final Color warning;
  final Color error;
  final Color onError;
  final Color accentBlue;
  final Color accentCoral;
  final Color accentOchre;

  Color get surfaceVariant => surfaceElevated;
  Color get inkButton => primary;
  Color get inkButtonForeground => onPrimary;

  static const light = MindspaceColors(
    background: Color(0xFFF6F7F2),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEDF1E9),
    primary: Color(0xFF436B53),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE1EBDF),
    secondary: Color(0xFFA47D4B),
    secondarySoft: Color(0xFFF2E9DC),
    textPrimary: Color(0xFF202B24),
    textSecondary: Color(0xFF536159),
    textDisabled: Color(0xFF879189),
    border: Color(0xFFDFE5DD),
    success: Color(0xFF437C59),
    warning: Color(0xFF956A2D),
    error: Color(0xFFB94D4D),
    onError: Color(0xFFFFFFFF),
    accentBlue: Color(0xFF426F78),
    accentCoral: Color(0xFF925D50),
    accentOchre: Color(0xFF8B6535),
  );

  static const dark = MindspaceColors(
    background: Color(0xFF121815),
    surface: Color(0xFF1D2621),
    surfaceElevated: Color(0xFF25332A),
    primary: Color(0xFFA8C5A0),
    onPrimary: Color(0xFF17271B),
    primarySoft: Color(0xFF2E4234),
    secondary: Color(0xFFD9BC91),
    secondarySoft: Color(0xFF3A3226),
    textPrimary: Color(0xFFF2F3ED),
    textSecondary: Color(0xFFB3BEB5),
    textDisabled: Color(0xFF77847A),
    border: Color(0xFF344138),
    success: Color(0xFF91B99A),
    warning: Color(0xFFD9BC91),
    error: Color(0xFFE09595),
    onError: Color(0xFF381918),
    accentBlue: Color(0xFF9DBFC4),
    accentCoral: Color(0xFFD4A89D),
    accentOchre: Color(0xFFD9BC91),
  );

  @override
  MindspaceColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? secondary,
    Color? secondarySoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? border,
    Color? success,
    Color? warning,
    Color? error,
    Color? onError,
    Color? accentBlue,
    Color? accentCoral,
    Color? accentOchre,
  }) {
    return MindspaceColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      secondary: secondary ?? this.secondary,
      secondarySoft: secondarySoft ?? this.secondarySoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      border: border ?? this.border,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      accentBlue: accentBlue ?? this.accentBlue,
      accentCoral: accentCoral ?? this.accentCoral,
      accentOchre: accentOchre ?? this.accentOchre,
    );
  }

  @override
  MindspaceColors lerp(covariant MindspaceColors? other, double t) {
    if (other == null) return this;
    return MindspaceColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      secondarySoft: Color.lerp(secondarySoft, other.secondarySoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      accentCoral: Color.lerp(accentCoral, other.accentCoral, t)!,
      accentOchre: Color.lerp(accentOchre, other.accentOchre, t)!,
    );
  }
}

extension MindspaceThemeContext on BuildContext {
  MindspaceColors get mindspaceColors {
    final theme = Theme.of(this);
    return theme.extension<MindspaceColors>() ??
        (theme.brightness == Brightness.dark
            ? MindspaceColors.dark
            : MindspaceColors.light);
  }
}
