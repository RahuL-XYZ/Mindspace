import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

/// Describes a primary destination in [AppBottomNavigation].
@immutable
class AppNavDestination {
  const AppNavDestination({
    required this.icon,
    this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String label;
}

/// Midnight Navy & Lavender visual tokens scoped to the floating navigation
/// and quick-log sheet so both light and dark themes feel cohesive and bespoke.
@immutable
class FloatingNavPalette {
  const FloatingNavPalette({
    required this.surface,
    required this.border,
    required this.shadow,
    required this.pill,
    required this.active,
    required this.inactive,
    required this.fabStart,
    required this.fabEnd,
    required this.fabForeground,
    required this.fabShadow,
    required this.sheetSurface,
    required this.tileSurface,
    required this.tileBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.scrim,
  });

  final Color surface;
  final Color border;
  final Color shadow;
  final Color pill;
  final Color active;
  final Color inactive;
  final Color fabStart;
  final Color fabEnd;
  final Color fabForeground;
  final Color fabShadow;
  final Color sheetSurface;
  final Color tileSurface;
  final Color tileBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color scrim;

  static const light = FloatingNavPalette(
    surface: Color(0xE6FFFFFF),
    border: Color(0x1A22294A),
    shadow: Color(0x1F181F40),
    pill: Color(0xFFEBE7FF),
    active: Color(0xFF6355D8),
    inactive: Color(0xFF6E7694),
    fabStart: Color(0xFF6A5AE0),
    fabEnd: Color(0xFF4E43B8),
    fabForeground: Color(0xFFFFFFFF),
    fabShadow: Color(0x526355D8),
    sheetSurface: Color(0xFAFFFFFF),
    tileSurface: Color(0xFFF3F4FA),
    tileBorder: Color(0x1422294A),
    textPrimary: Color(0xFF181E3A),
    textSecondary: Color(0xFF626A88),
    scrim: Color(0x5510142A),
  );

  static const dark = FloatingNavPalette(
    surface: Color(0xDC151B32),
    border: Color(0x2EB6ADFF),
    shadow: Color(0x73000000),
    pill: Color(0x2EA79BFF),
    active: Color(0xFFB7ACFF),
    inactive: Color(0xFF8C95B8),
    fabStart: Color(0xFF9C8FFF),
    fabEnd: Color(0xFF6F61E8),
    fabForeground: Color(0xFF0E1124),
    fabShadow: Color(0x558476FF),
    sheetSurface: Color(0xF7141A30),
    tileSurface: Color(0xFF1B2240),
    tileBorder: Color(0x21B6ADFF),
    textPrimary: Color(0xFFEEF0FA),
    textSecondary: Color(0xFF9AA2C2),
    scrim: Color(0x9904060F),
  );

  static FloatingNavPalette of(BuildContext context) {
    final c = context.mindspaceColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FloatingNavPalette(
      surface: c.surface.withValues(alpha: isDark ? 0.88 : 0.92),
      border: isDark
          ? c.primary.withValues(alpha: 0.20)
          : c.border,
      shadow: isDark ? const Color(0x73000000) : const Color(0x1F181F40),
      pill: c.primarySoft,
      active: c.primary,
      inactive: c.textSecondary,
      fabStart: isDark ? const Color(0xFFA89BFF) : const Color(0xFF6B5CE0),
      fabEnd: isDark ? const Color(0xFF7A6AE8) : const Color(0xFF4B3FB8),
      fabForeground: c.onPrimary,
      fabShadow: c.primary.withValues(alpha: isDark ? 0.34 : 0.32),
      sheetSurface: c.surface.withValues(alpha: 0.97),
      tileSurface: c.surfaceElevated,
      tileBorder: c.border,
      textPrimary: c.textPrimary,
      textSecondary: c.textSecondary,
      scrim: isDark ? const Color(0x9904060F) : const Color(0x5510142A),
    );
  }
}

/// Concept 3: Floating Midnight Navy & Lavender bottom navigation bar with
/// four primary destinations split around a central animated Quick-Log button.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
    this.onQuickLogTap,
    this.isQuickLogOpen = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavDestination> destinations;
  final VoidCallback? onQuickLogTap;
  final bool isQuickLogOpen;

  @override
  Widget build(BuildContext context) {
    final palette = FloatingNavPalette.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);

    final midpoint = destinations.length ~/ 2;
    final leftItems = destinations.take(midpoint).toList();
    final rightItems = destinations.skip(midpoint).toList();

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppDimensions.contentMaxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimensions.lg,
              AppDimensions.xs,
              AppDimensions.lg,
              AppDimensions.sm,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.sm,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: palette.border),
                    boxShadow: [
                      BoxShadow(
                        color: palette.shadow,
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < leftItems.length; i++)
                        Expanded(
                          child: _NavTabButton(
                            destination: leftItems[i],
                            selected: i == currentIndex,
                            palette: palette,
                            duration: duration,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onTap(i);
                            },
                          ),
                        ),
                      if (onQuickLogTap != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                          ),
                          child: _QuickLogCenterButton(
                            isOpen: isQuickLogOpen,
                            palette: palette,
                            duration: duration,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              onQuickLogTap!();
                            },
                          ),
                        ),
                      for (var i = 0; i < rightItems.length; i++)
                        Expanded(
                          child: _NavTabButton(
                            destination: rightItems[i],
                            selected: (midpoint + i) == currentIndex,
                            palette: palette,
                            duration: duration,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onTap(midpoint + i);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatefulWidget {
  const _NavTabButton({
    required this.destination,
    required this.selected,
    required this.palette,
    required this.duration,
    required this.onTap,
  });

  final AppNavDestination destination;
  final bool selected;
  final FloatingNavPalette palette;
  final Duration duration;
  final VoidCallback onTap;

  @override
  State<_NavTabButton> createState() => _NavTabButtonState();
}

class _NavTabButtonState extends State<_NavTabButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final selected = widget.selected;
    final duration = widget.duration;
    final iconData = selected
        ? (widget.destination.activeIcon ?? widget.destination.icon)
        : widget.destination.icon;

    return Semantics(
      selected: selected,
      button: true,
      label: widget.destination.label,
      child: Tooltip(
        message: widget.destination.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? 0.92 : 1.0,
            duration: duration == Duration.zero
                ? Duration.zero
                : const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(
                minHeight: AppDimensions.minTouchTarget,
                minWidth: AppDimensions.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.xs,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: selected ? palette.pill : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      iconData,
                      size: AppDimensions.iconMd,
                      color: selected ? palette.active : palette.inactive,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.35),
                          end: Offset.zero,
                        ).animate(animation),
                        child: SizeTransition(
                          sizeFactor: animation,
                          alignment: Alignment.topCenter,
                          child: child,
                        ),
                      ),
                    ),
                    child: selected
                        ? Padding(
                            key: ValueKey('label_${widget.destination.label}'),
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              widget.destination.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: palette.active,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey('label_empty')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickLogCenterButton extends StatefulWidget {
  const _QuickLogCenterButton({
    required this.isOpen,
    required this.palette,
    required this.duration,
    required this.onTap,
  });

  final bool isOpen;
  final FloatingNavPalette palette;
  final Duration duration;
  final VoidCallback onTap;

  @override
  State<_QuickLogCenterButton> createState() => _QuickLogCenterButtonState();
}

class _QuickLogCenterButtonState extends State<_QuickLogCenterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final label = widget.isOpen ? 'Close quick log menu' : 'Open quick log menu';

    return Semantics(
      button: true,
      expanded: widget.isOpen,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? 0.90 : 1.0,
            duration: widget.duration == Duration.zero
                ? Duration.zero
                : const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: widget.duration,
              curve: Curves.easeOutCubic,
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [palette.fabStart, palette.fabEnd],
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.fabShadow,
                    blurRadius: widget.isOpen ? 18 : 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: AnimatedRotation(
                turns: widget.isOpen ? 0.125 : 0.0, // 0° -> 45° (+ to ×)
                duration: widget.duration,
                curve: Curves.easeOutCubic,
                child: Icon(
                  Icons.add_rounded,
                  size: 28,
                  color: palette.fabForeground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
