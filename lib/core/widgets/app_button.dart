import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

/// Primary action button with optional icon and loading spinner.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isOutlined = false,
    this.isFullWidth = true,
    this.backgroundColor,
    this.isLoading = false,
    this.loadingLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isOutlined;
  final bool isFullWidth;
  final Color? backgroundColor;
  final bool isLoading;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final effectiveOnPressed = isLoading ? null : onPressed;
    final spinnerColor = colors.textSecondary;

    final Widget content = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: spinnerColor,
                ),
              ),
              if (loadingLabel != null) ...[
                const SizedBox(width: AppDimensions.sm),
                Flexible(child: Text(loadingLabel!)),
              ] else ...[
                const SizedBox(width: AppDimensions.sm),
                Flexible(child: Text(label)),
              ],
            ],
          )
        : Text(label);

    final child = (!isLoading && icon != null)
        ? (isOutlined
              ? OutlinedButton.icon(
                  onPressed: effectiveOnPressed,
                  icon: Icon(icon, size: AppDimensions.iconSm),
                  label: Text(label),
                )
              : FilledButton.icon(
                  onPressed: effectiveOnPressed,
                  style: backgroundColor != null
                      ? FilledButton.styleFrom(backgroundColor: backgroundColor)
                      : null,
                  icon: Icon(icon, size: AppDimensions.iconSm),
                  label: Text(label),
                ))
        : (isOutlined
              ? OutlinedButton(onPressed: effectiveOnPressed, child: content)
              : FilledButton(
                  onPressed: effectiveOnPressed,
                  style: backgroundColor != null
                      ? FilledButton.styleFrom(backgroundColor: backgroundColor)
                      : null,
                  child: content,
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
    this.size = AppDimensions.minTouchTarget,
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
      shape: CircleBorder(side: BorderSide(color: colors.border, width: 1)),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size.clamp(AppDimensions.minTouchTarget, double.infinity),
          height: size.clamp(AppDimensions.minTouchTarget, double.infinity),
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
