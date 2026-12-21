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

  Color get onSecondary => const Color(0xFF141830);
  Color get information => accentBlue;
  Color get chartPrimary => primary;
  Color get chartGrid => border;

  Color get surfaceVariant => surfaceElevated;
  Color get inkButton => primary;

  static const light = MindspaceColors(
    background: Color(0xFFF4F5FA),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFECEEF7),
    primary: Color(0xFF5B4DD4),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFEBE7FF),
    secondary: Color(0xFF7E72E5),
    secondarySoft: Color(0xFFF0EEFF),
    textPrimary: Color(0xFF181E3A),
    textSecondary: Color(0xFF5A6282),
    textDisabled: Color(0xFF8B92AD),
    border: Color(0xFFE0E3F0),
    success: Color(0xFF2E6F5E),
    warning: Color(0xFF8F6224),
    error: Color(0xFFB83B4A),
    onError: Color(0xFFFFFFFF),
    accentBlue: Color(0xFF3E6896),
    accentCoral: Color(0xFF9E5A6B),
    accentOchre: Color(0xFF876335),
  );

  static const dark = MindspaceColors(
    background: Color(0xFF0D1120),
    surface: Color(0xFF161C33),
    surfaceElevated: Color(0xFF1F2744),
    primary: Color(0xFFB7ACFF),
    onPrimary: Color(0xFF121630),
    primarySoft: Color(0xFF2A2E52),
    secondary: Color(0xFF9E91F8),
    secondarySoft: Color(0xFF262A4D),
    textPrimary: Color(0xFFEEF0FA),
    textSecondary: Color(0xFF9CA5C7),
    textDisabled: Color(0xFF6D7596),
    border: Color(0xFF2B3354),
    success: Color(0xFF84C4AE),
    warning: Color(0xFFDFBA84),
    error: Color(0xFFEC8F9A),
    onError: Color(0xFF361319),
    accentBlue: Color(0xFF8FB4E8),
    accentCoral: Color(0xFFE0A3B2),
    accentOchre: Color(0xFFDFBA84),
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
