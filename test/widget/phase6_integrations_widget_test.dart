import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/features/integrations/presentation/screens/integrations_screen.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('IntegrationsScreen persists privacy toggles and shows honest boundaries', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const IntegrationsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Export JSON backup'), findsOneWidget);
    expect(find.text('Export CSV summary'), findsOneWidget);
    expect(find.text('Restore from JSON'), findsOneWidget);

    await tester.tap(find.text('Quiet hours'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('notif_quiet_enabled'), isTrue);
    expect(find.text('Paused from 22:00 to 7:00'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Health Connect / HealthKit'),
      200,
    );
    expect(find.text('Health Connect / HealthKit'), findsOneWidget);
  });
}
