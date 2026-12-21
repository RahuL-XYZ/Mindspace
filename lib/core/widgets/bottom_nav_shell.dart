import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/soundscapes/presentation/widgets/soundscape_mini_player.dart';
import '../theme/app_dimensions.dart';
import 'app_bottom_navigation.dart';
import 'quick_log_sheet.dart';

class BottomNavShell extends StatefulWidget {
  const BottomNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<BottomNavShell> createState() => _BottomNavShellState();
}

class _BottomNavShellState extends State<BottomNavShell>
    with SingleTickerProviderStateMixin {
  static const _destinations = [
    AppNavDestination(
      icon: Icons.wb_sunny_outlined,
      activeIcon: Icons.wb_sunny_rounded,
      label: 'Today',
    ),
    AppNavDestination(
      icon: Icons.eco_outlined,
      activeIcon: Icons.eco_rounded,
      label: 'Life',
    ),
    AppNavDestination(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Journal',
    ),
    AppNavDestination(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: 'Insights',
    ),
  ];

  late final AnimationController _quickLogController;
  bool _quickLogOpen = false;

  @override
  void initState() {
    super.initState();
    _quickLogController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _quickLogController.dispose();
    super.dispose();
  }

  void _toggleQuickLog() {
    if (_quickLogOpen) {
      _closeQuickLog();
    } else {
      _openQuickLog();
    }
  }

  void _openQuickLog() {
    FocusScope.of(context).unfocus();
    setState(() => _quickLogOpen = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      _quickLogController.value = 1.0;
    } else {
      _quickLogController.forward();
    }
  }

  void _closeQuickLog() {
    if (!_quickLogOpen) return;
    setState(() => _quickLogOpen = false);
    if (MediaQuery.disableAnimationsOf(context)) {
      _quickLogController.value = 0.0;
    } else {
      _quickLogController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final shell = widget.navigationShell;

    return PopScope(
      canPop: !_quickLogOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _quickLogOpen) _closeQuickLog();
      },
      child: Stack(
        children: [
          Scaffold(
            resizeToAvoidBottomInset: false,
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppDimensions.contentMaxWidth,
                ),
                child: SizedBox.expand(child: shell),
              ),
            ),
            bottomNavigationBar: keyboardVisible
                ? null
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SoundscapeMiniPlayer(),
                      AppBottomNavigation(
                        currentIndex: shell.currentIndex,
                        destinations: _destinations,
                        isQuickLogOpen: _quickLogOpen,
                        onQuickLogTap: _toggleQuickLog,
                        onTap: (index) {
                          _closeQuickLog();
                          FocusScope.of(context).unfocus();
                          shell.goBranch(
                            index,
                            initialLocation: index == shell.currentIndex,
                          );
                        },
                      ),
                    ],
                  ),
          ),
          AnimatedBuilder(
            animation: _quickLogController,
            builder: (context, _) {
              if (!_quickLogOpen && _quickLogController.isDismissed) {
                return const SizedBox.shrink();
              }
              return QuickLogOverlay(
                animation: _quickLogController,
                onDismiss: _closeQuickLog,
              );
            },
          ),
        ],
      ),
    );
  }
}
