import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const fontFamily = 'Manrope';
  static const editorialFamily = 'Lora';
  static const fontFallback = ['Roboto', 'Arial'];

  static TextTheme buildTextTheme(Color primary, Color secondary) {
    TextStyle style(
      double size,
      FontWeight weight, {
      bool muted = false,
      bool editorial = false,
      double height = 1.35,
    }) {
      return TextStyle(
        fontFamily: editorial ? editorialFamily : fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: size,
        fontWeight: weight,
        fontVariations: [FontVariation.weight(weight.value.toDouble())],
        height: height,
        color: muted ? secondary : primary,
      );
    }

    const regular = FontWeight.w400;
    const medium = FontWeight.w500;
    const semibold = FontWeight.w600;
    return TextTheme(
      displayLarge: style(34, medium, editorial: true, height: 1.16),
      displayMedium: style(32, medium, editorial: true, height: 1.18),
      displaySmall: style(30, medium, editorial: true, height: 1.18),
      headlineLarge: style(28, semibold, height: 1.22),
      headlineMedium: style(26, semibold, height: 1.24),
      headlineSmall: style(20, semibold),
      titleLarge: style(18, semibold),
      titleMedium: style(16, semibold),
      titleSmall: style(14, semibold),
      bodyLarge: style(16, regular, height: 1.55),
      bodyMedium: style(14, regular, height: 1.48),
      bodySmall: style(13, regular, muted: true),
      labelLarge: style(14, semibold),
      labelMedium: style(13, medium, muted: true),
      labelSmall: style(12, medium, muted: true),
    );
  }
}
