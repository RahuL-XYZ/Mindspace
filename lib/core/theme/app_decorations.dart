import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppDecorations {
  static BoxDecoration screenBackdrop(MindspaceColors colors) =>
      BoxDecoration(color: colors.background);
}
