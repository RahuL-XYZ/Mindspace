import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

class AppNavDestination {
  const AppNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Floating pill-shaped bottom navigation bar matching the reference UI,
/// featuring the signature lime-to-yellow radial glow behind the active icon.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.destinations,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppNavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.lg,
          AppDimensions.xs,
          AppDimensions.lg,
          AppDimensions.md,
        ),
        child: Container(
          height: AppDimensions.navBarHeight,
          decoration: BoxDecoration(
            color: colors.navBarBackground,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
            border: Border.all(color: colors.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: colors.shadow,
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(destinations.length, (index) {
              final item = destinations[index];
              final isSelected = index == currentIndex;

              return Expanded(
                child: Tooltip(
                  message: item.label,
                  child: Semantics(
                    label: item.label,
                    selected: isSelected,
                    button: true,
                    child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                    child: SizedBox(
                      height: AppDimensions.navBarHeight,
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: isSelected ? 46 : 40,
                          height: isSelected ? 46 : 40,
                          decoration: isSelected
                              ? BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      colors.secondary,
                                      colors.secondary.withValues(alpha: 0.45),
                                      colors.primary.withValues(alpha: 0.12),
                                    ],
                                    stops: const [0.35, 0.75, 1.0],
                                  ),
                                )
                              : null,
                          child: Icon(
                            isSelected ? item.selectedIcon : item.icon,
                            size: 23,
                            color: isSelected
                                ? (Theme.of(context).brightness ==
                                        Brightness.light
                                    ? colors.textPrimary
                                    : AppColors.backgroundDark)
                                : colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
