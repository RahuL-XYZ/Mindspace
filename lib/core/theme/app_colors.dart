import 'package:flutter/material.dart';

/// Raw color tokens and ThemeExtension for Mindspace's warm organic design system.
/// Derived directly from the reference UI in Light Mode, with an independently
/// crafted Dark Mode preserving the same warm brand identity.
abstract final class AppColors {
  // Brand & Accent Tokens
  static const Color primary = Color(0xFFF4B65B); // Warm Honey / Amber
  static const Color primaryDark = Color(0xFFF5BE6B);
  static const Color primarySoft = Color(0xFFFCECD4);
  static const Color primarySoftDark = Color(0xFF3A2E1C);

  static const Color secondary = Color(0xFFC8E86C); // Fresh Lime / Chartreuse
  static const Color secondaryDark = Color(0xFFBEE05E);
  static const Color secondarySoft = Color(0xFFEFF8D5);
  static const Color secondarySoftDark = Color(0xFF2B361A);

  static const Color accentBlue = Color(0xFF8FD3E8); // Soft Sky Blue
  static const Color accentCoral = Color(0xFFF2A391); // Soft Peach / Coral
  static const Color accentButter = Color(0xFFF5D663); // Soft Butter Yellow
  static const Color accentLavender = Color(0xFFB5A9E8);

  // Semantic Status
  static const Color success = Color(0xFF7CB85A);
  static const Color successSoft = Color(0xFFE9F4DF);
  static const Color warning = Color(0xFFF4B65B);
  static const Color error = Color(0xFFE0625C);
  static const Color mutedBlue = Color(0xFF6FB5CC);

  // Light Mode Surfaces & Ink (Harmonized with warm almond #E1D3C6 backdrop)
  static const Color backgroundLight = Color(0xFFE1D3C6);
  static const Color backgroundTintLight = Color(0xFFEDE4DB);
  static const Color surfaceLight = Color(0xFFFDFBF8);
  static const Color surfaceVariantLight = Color(0xFFF0E6DC);
  static const Color surfaceElevatedLight = Color(0xFFFFFDF9);
  static const Color textPrimaryLight = Color(0xFF1A1714);
  static const Color textSecondaryLight = Color(0xFF5F564D);
  static const Color textMutedLight = Color(0xFF7D7369);
  static const Color borderLight = Color(0xFFDCD0C4);
  static const Color shadowLight = Color(0x182A1E14);

  // Dark Mode Surfaces & Ink (Warm Charcoal / Umber)
  static const Color backgroundDark = Color(0xFF161512);
  static const Color backgroundTintDark = Color(0xFF1C1A16);
  static const Color surfaceDark = Color(0xFF22201C);
  static const Color surfaceVariantDark = Color(0xFF2C2923);
  static const Color surfaceElevatedDark = Color(0xFF2A2722);
  static const Color textPrimaryDark = Color(0xFFF5F0E8);
  static const Color textSecondaryDark = Color(0xFFABA397);
  static const Color textMutedDark = Color(0xFF777066);
  static const Color borderDark = Color(0xFF36322B);
  static const Color shadowDark = Color(0x40000000);

  // Mood Palette (matching the 5 expressive mood faces in reference)
  static const Color moodGreat = Color(0xFF9DD458);
  static const Color moodGood = Color(0xFFF4D150);
  static const Color moodOkay = Color(0xFF89CCE2);
  static const Color moodLow = Color(0xFFF1A3AF);
  static const Color moodAnxious = Color(0xFFE5534B);
}

/// ThemeExtension providing semantic surface, accent, and gradient colors
/// that automatically adapt between Light and Dark themes.
@immutable
class MindspaceColors extends ThemeExtension<MindspaceColors> {
  const MindspaceColors({
    required this.background,
    required this.backgroundTint,
    required this.surface,
    required this.surfaceVariant,
    required this.surfaceElevated,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.shadow,
    required this.primary,
    required this.primarySoft,
    required this.secondary,
    required this.secondarySoft,
    required this.accentBlue,
    required this.accentCoral,
    required this.accentButter,
    required this.inkButton,
    required this.inkButtonForeground,
    required this.limeCardStart,
    required this.limeCardEnd,
    required this.navBarBackground,
  });

  final Color background;
  final Color backgroundTint;
  final Color surface;
  final Color surfaceVariant;
  final Color surfaceElevated;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color shadow;
  final Color primary;
  final Color primarySoft;
  final Color secondary;
  final Color secondarySoft;
  final Color accentBlue;
  final Color accentCoral;
  final Color accentButter;
  final Color inkButton;
  final Color inkButtonForeground;
  final Color limeCardStart;
  final Color limeCardEnd;
  final Color navBarBackground;

  static const light = MindspaceColors(
    background: AppColors.backgroundLight,
    backgroundTint: AppColors.backgroundTintLight,
    surface: AppColors.surfaceLight,
    surfaceVariant: AppColors.surfaceVariantLight,
    surfaceElevated: AppColors.surfaceElevatedLight,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textMuted: AppColors.textMutedLight,
    border: AppColors.borderLight,
    shadow: AppColors.shadowLight,
    primary: AppColors.primary,
    primarySoft: AppColors.primarySoft,
    secondary: AppColors.secondary,
    secondarySoft: AppColors.secondarySoft,
    accentBlue: AppColors.accentBlue,
    accentCoral: AppColors.accentCoral,
    accentButter: AppColors.accentButter,
    inkButton: Color(0xFF1A1A1A),
    inkButtonForeground: Color(0xFFFDFBF7),
    limeCardStart: Color(0xFFF7F2D9),
    limeCardEnd: Color(0xFFC8E86C),
    navBarBackground: Color(0xFFFDFBF7),
  );

  static const dark = MindspaceColors(
    background: AppColors.backgroundDark,
    backgroundTint: AppColors.backgroundTintDark,
    surface: AppColors.surfaceDark,
    surfaceVariant: AppColors.surfaceVariantDark,
    surfaceElevated: AppColors.surfaceElevatedDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    border: AppColors.borderDark,
    shadow: AppColors.shadowDark,
    primary: AppColors.primaryDark,
    primarySoft: AppColors.primarySoftDark,
    secondary: AppColors.secondaryDark,
    secondarySoft: AppColors.secondarySoftDark,
    accentBlue: Color(0xFF72BCD4),
    accentCoral: Color(0xFFE08C79),
    accentButter: Color(0xFFE3C252),
    inkButton: Color(0xFFF5F0E8),
    inkButtonForeground: Color(0xFF161512),
    limeCardStart: Color(0xFF282B1E),
    limeCardEnd: Color(0xFF394520),
    navBarBackground: Color(0xFF24211D),
  );

  @override
  MindspaceColors copyWith({
    Color? background,
    Color? backgroundTint,
    Color? surface,
    Color? surfaceVariant,
    Color? surfaceElevated,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? shadow,
    Color? primary,
    Color? primarySoft,
    Color? secondary,
    Color? secondarySoft,
    Color? accentBlue,
    Color? accentCoral,
    Color? accentButter,
    Color? inkButton,
    Color? inkButtonForeground,
    Color? limeCardStart,
    Color? limeCardEnd,
    Color? navBarBackground,
  }) {
    return MindspaceColors(
      background: background ?? this.background,
      backgroundTint: backgroundTint ?? this.backgroundTint,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      secondary: secondary ?? this.secondary,
      secondarySoft: secondarySoft ?? this.secondarySoft,
      accentBlue: accentBlue ?? this.accentBlue,
      accentCoral: accentCoral ?? this.accentCoral,
      accentButter: accentButter ?? this.accentButter,
      inkButton: inkButton ?? this.inkButton,
      inkButtonForeground: inkButtonForeground ?? this.inkButtonForeground,
      limeCardStart: limeCardStart ?? this.limeCardStart,
      limeCardEnd: limeCardEnd ?? this.limeCardEnd,
      navBarBackground: navBarBackground ?? this.navBarBackground,
    );
  }

  @override
  MindspaceColors lerp(ThemeExtension<MindspaceColors>? other, double t) {
    if (other is! MindspaceColors) return this;
    return MindspaceColors(
      background: Color.lerp(background, other.background, t)!,
      backgroundTint: Color.lerp(backgroundTint, other.backgroundTint, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      secondarySoft: Color.lerp(secondarySoft, other.secondarySoft, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      accentCoral: Color.lerp(accentCoral, other.accentCoral, t)!,
      accentButter: Color.lerp(accentButter, other.accentButter, t)!,
      inkButton: Color.lerp(inkButton, other.inkButton, t)!,
      inkButtonForeground:
          Color.lerp(inkButtonForeground, other.inkButtonForeground, t)!,
      limeCardStart: Color.lerp(limeCardStart, other.limeCardStart, t)!,
      limeCardEnd: Color.lerp(limeCardEnd, other.limeCardEnd, t)!,
      navBarBackground:
          Color.lerp(navBarBackground, other.navBarBackground, t)!,
    );
  }
}

extension MindspaceThemeX on BuildContext {
  MindspaceColors get mindspaceColors =>
      Theme.of(this).extension<MindspaceColors>() ?? MindspaceColors.light;
}
