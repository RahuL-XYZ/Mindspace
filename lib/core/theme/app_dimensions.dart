/// Centralized spacing, radii, and sizing tokens for Mindspace.
abstract final class AppDimensions {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double huge = 48.0;

  // Unified 5px corner radius across all cards, buttons, inputs, and sheets
  static const double radiusCommon = 20.0;
  static const double radiusXs = radiusCommon;
  static const double radiusSm = radiusCommon;
  static const double radiusMd = radiusCommon;
  static const double radiusLg = radiusCommon;
  static const double radiusXl = radiusCommon;
  static const double radiusPill = radiusCommon;

  // Component sizing
  static const double minTouchTarget = 48.0;
  static const double buttonHeight = 50.0;
  static const double iconSm = 18.0;
  static const double iconMd = 22.0;
  static const double iconLg = 26.0;
  static const double navBarHeight = 68.0;
}
