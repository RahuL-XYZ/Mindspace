import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/soundscapes/presentation/widgets/soundscape_mini_player.dart';
import '../theme/app_dimensions.dart';
import 'app_bottom_navigation.dart';

class BottomNavShell extends StatelessWidget {
  const BottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    AppNavDestination(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Today',
    ),
    AppNavDestination(
      icon: Icons.checklist_outlined,
      selectedIcon: Icons.checklist_rounded,
      label: 'Track',
    ),
    AppNavDestination(
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book_rounded,
      label: 'Journal',
    ),
    AppNavDestination(
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
      label: 'Insights',
    ),
    AppNavDestination(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppDimensions.contentMaxWidth,
          ),
          child: SizedBox.expand(child: navigationShell),
        ),
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SoundscapeMiniPlayer(),
                AppBottomNavigation(
                  currentIndex: navigationShell.currentIndex,
                  destinations: _destinations,
                  onTap: (index) {
                    FocusScope.of(context).unfocus();
                    navigationShell.goBranch(
                      index,
                      initialLocation: index == navigationShell.currentIndex,
                    );
                  },
                ),
              ],
            ),
    );
  }
}
