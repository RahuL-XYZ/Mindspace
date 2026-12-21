import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/core/widgets/app_bottom_navigation.dart';
import 'package:mindspace/core/widgets/quick_log_sheet.dart';

void main() {
  const destinations = [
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

  testWidgets('Floating nav renders 4 tabs, active label, and central quick-log button', (
    tester,
  ) async {
    int? tappedTab;
    var quickLogTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          bottomNavigationBar: AppBottomNavigation(
            currentIndex: 1,
            destinations: destinations,
            onTap: (index) => tappedTab = index,
            onQuickLogTap: () => quickLogTaps++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Only selected tab displays visible label text.
    expect(find.text('Life'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    expect(find.text('Journal'), findsNothing);
    expect(find.text('Insights'), findsNothing);

    await tester.tap(find.byTooltip('Journal'));
    await tester.pumpAndSettle();
    expect(tappedTab, 2);

    // Central quick-log button does not mutate tab selection.
    tappedTab = null;
    await tester.tap(find.byTooltip('Open quick log menu'));
    await tester.pumpAndSettle();
    expect(quickLogTaps, 1);
    expect(tappedTab, isNull);
  });

  testWidgets('QuickLogOverlay shows all 9 real actions with no overflow at narrow width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var dismissed = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.4),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: QuickLogOverlay(
                animation: const AlwaysStoppedAnimation(1.0),
                onDismiss: () => dismissed = true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in [
      'Water',
      'Mood',
      'Sleep',
      'Habit',
      'Task',
      'Focus',
      'Workout',
      'Expense',
      'Journal',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    // Verify no layout overflow exceptions occurred.
    expect(tester.takeException(), isNull);

    // Tapping outside (on the scrim above the sheet) dismisses the overlay.
    await tester.tapAt(const Offset(160, 20));
    await tester.pump();
    expect(dismissed, isTrue);
  });
}
