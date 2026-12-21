import 'package:flutter/material.dart';

/// Shared spacing, shape, and interaction sizes in logical pixels.
abstract final class AppDimensions {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  static const double radiusXs = 8;
  static const double radiusSm = 12;
  static const double radiusMd = 14;
  static const double radiusCommon = radiusMd;
  static const double radiusLg = 18;
  static const double radiusXl = 20;
  static const double radiusPill = 24;

  static const double flatElevation = 0;
  static const double focusStroke = 2;
  static const double progressHeight = 6;
  static const double moodIconSize = 32;
  static const double narrowContentWidth = 520;

  static const double minTouchTarget = 48;
  static const double buttonHeight = 48;
  static const double iconSm = 18;
  static const double iconMd = 22;
  static const double iconLg = 26;
  static const double contentMaxWidth = 680;

  static const pagePadding = EdgeInsets.fromLTRB(xl, lg, xl, xxl);
  static const motion = Duration(milliseconds: 200);

  static Duration transition(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true
      ? Duration.zero
      : motion;
}
