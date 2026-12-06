import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

enum AppCardVariant { standard, inner, accent }

/// Shared surface with an optional ripple and a consistent corner radius.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimensions.lg),
    this.margin,
    this.radius = AppDimensions.radiusLg,
    this.variant = AppCardVariant.standard,
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final AppCardVariant variant;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final background =
        color ??
        switch (variant) {
          AppCardVariant.standard => colors.surface,
          AppCardVariant.inner => colors.surfaceElevated,
          AppCardVariant.accent => colors.primarySoft,
        };
    final content = Padding(padding: padding, child: child);
    final surface = Material(
      color: background,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
    return margin == null ? surface : Padding(padding: margin!, child: surface);
  }
}
