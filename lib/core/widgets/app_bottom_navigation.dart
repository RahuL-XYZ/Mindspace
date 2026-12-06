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
    final labelStyle = Theme.of(context).textTheme.labelSmall;
    return Material(
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDimensions.contentMaxWidth,
              ),
              child: Row(
                children: [
                  for (final (index, item) in destinations.indexed)
                    Expanded(
                      child: Semantics(
                        selected: index == currentIndex,
                        button: true,
                        child: InkWell(
                          onTap: () => onTap(index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppDimensions.sm,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedContainer(
                                  duration: AppDimensions.transition(context),
                                  curve: Curves.easeOut,
                                  width: index == currentIndex ? 48 : 34,
                                  height: 30,
                                  decoration: ShapeDecoration(
                                    shape: const StadiumBorder(),
                                    color: index == currentIndex
                                        ? colors.primarySoft
                                        : Colors.transparent,
                                  ),
                                  child: Icon(
                                    index == currentIndex
                                        ? item.selectedIcon
                                        : item.icon,
                                    size: AppDimensions.iconMd,
                                    color: index == currentIndex
                                        ? colors.primary
                                        : colors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppDimensions.xs),
                                Text(
                                  item.label,
                                  textAlign: TextAlign.center,
                                  style: labelStyle?.copyWith(
                                    color: index == currentIndex
                                        ? colors.textPrimary
                                        : colors.textSecondary,
                                    fontWeight: index == currentIndex
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
