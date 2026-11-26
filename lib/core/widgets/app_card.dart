import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_decorations.dart';
import '../theme/app_dimensions.dart';

enum AppCardVariant { standard, inner, limeGradient }

/// Reusable rounded card that adapts to Light & Dark themes using [MindspaceColors].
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
    this.withShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final AppCardVariant variant;
  final Color? color;
  final VoidCallback? onTap;
  final bool withShadow;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final decoration = switch (variant) {
      AppCardVariant.standard => AppDecorations.card(
          colors,
          radius: radius,
          color: color,
          withShadow: withShadow,
        ),
      AppCardVariant.inner => AppDecorations.innerCard(
          colors,
          radius: radius,
          color: color,
        ),
      AppCardVariant.limeGradient => AppDecorations.limeGradientCard(
          colors,
          radius: radius,
        ),
    };

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      );
    }

    return Container(
      margin: margin,
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}
