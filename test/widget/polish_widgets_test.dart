import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindspace/core/constants/app_strings.dart';
import 'package:mindspace/core/theme/app_colors.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/features/home/presentation/widgets/daily_affirmation_card.dart';
import 'package:mindspace/features/profile/presentation/widgets/appearance_selector.dart';

void main() {
  test('secondary text meets AA on all shared card and page surfaces', () {
    for (final colors in [MindspaceColors.light, MindspaceColors.dark]) {
      for (final background in [
        colors.background,
        colors.surface,
        colors.surfaceElevated,
        colors.primarySoft,
        colors.secondarySoft,
      ]) {
        final foregroundLuminance = colors.textSecondary.computeLuminance();
        final backgroundLuminance = background.computeLuminance();
        final ratio =
            (math.max(foregroundLuminance, backgroundLuminance) + 0.05) /
            (math.min(foregroundLuminance, backgroundLuminance) + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5));
      }
      expect(colors.textDisabled, isNot(colors.textSecondary));
    }
  });

  testWidgets('appearance segments are even and keep their size at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var mode = ThemeMode.system;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: AppearanceSelector(
                selected: mode,
                onChanged: (value) => setState(() => mode = value),
              ),
            ),
          ),
        ),
      ),
    );

    final segments = find.descendant(
      of: find.byType(AppearanceSelector),
      matching: find.byType(TextButton),
    );
    expect(segments, findsNWidgets(3));
    final before = List.generate(
      3,
      (index) => tester.getSize(segments.at(index)),
    );
    expect(
      before.map((size) => size.width),
      everyElement(closeTo(256 / 3, 0.1)),
    );
    expect(
      before.map((size) => size.height),
      everyElement(before.first.height),
    );
    expect(before.first.height, greaterThanOrEqualTo(48));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(mode, ThemeMode.dark);
    expect(
      List.generate(3, (index) => tester.getSize(segments.at(index))),
      before,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('affirmation text wraps and both actions work at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: DailyAffirmationCard(),
            ),
          ),
        ),
        GoRoute(
          path: '/exercises/breathing',
          builder: (_, _) => const Scaffold(body: Text('Breathing route')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    final affirmation = find.byWidgetPredicate(
      (widget) =>
          widget is Text && AppStrings.affirmations.contains(widget.data),
    );
    final seen = <String>{};
    for (var i = 0; i < AppStrings.affirmations.length; i++) {
      seen.add(tester.widget<Text>(affirmation).data!);
      await tester.tap(find.byTooltip('Next affirmation'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(seen, hasLength(AppStrings.affirmations.length));
    await tester.ensureVisible(find.text('Start breathing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start breathing'));
    await tester.pumpAndSettle();
    expect(find.text('Breathing route'), findsOneWidget);
  });
}
