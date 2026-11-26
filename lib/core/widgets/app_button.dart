import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

/// Pill-shaped primary button matching the reference UI's tactile dark/amber buttons.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isOutlined = false,
    this.isFullWidth = true,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isOutlined;
  final bool isFullWidth;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final child = icon != null
        ? (isOutlined
            ? OutlinedButton.icon(
                onPressed: onPressed,
                icon: Icon(icon, size: AppDimensions.iconSm),
                label: Text(label),
              )
            : FilledButton.icon(
                onPressed: onPressed,
                style: backgroundColor != null
                    ? FilledButton.styleFrom(backgroundColor: backgroundColor)
                    : null,
                icon: Icon(icon, size: AppDimensions.iconSm),
                label: Text(label),
              ))
        : (isOutlined
            ? OutlinedButton(onPressed: onPressed, child: Text(label))
            : FilledButton(
                onPressed: onPressed,
                style: backgroundColor != null
                    ? FilledButton.styleFrom(backgroundColor: backgroundColor)
                    : null,
                child: Text(label),
              ));

    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: child);
    }
    return child;
  }
}

/// Circular icon button used for app bar actions, play/pause controls, and notifications.
class AppCircleIconButton extends StatelessWidget {
  const AppCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 20,
    this.backgroundColor,
    this.iconColor,
    this.showBadgeDot = false,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color? backgroundColor;
  final Color? iconColor;
  final bool showBadgeDot;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final button = Material(
      color: backgroundColor ?? colors.surface,
      shape: CircleBorder(
        side: BorderSide(color: colors.border, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                size: iconSize,
                color: iconColor ?? colors.textPrimary,
              ),
              if (showBadgeDot)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: backgroundColor ?? colors.surface,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
