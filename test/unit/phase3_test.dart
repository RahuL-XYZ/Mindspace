import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/features/exercises/providers/exercises_provider.dart';
import 'package:mindspace/features/profile/providers/notification_settings_provider.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('NotificationSettingsNotifier', () {
    test('defaults all reminders to off and schedules next occurrence',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final reminders = container.read(notificationSettingsProvider);
      expect(reminders.length, 4);
      expect(reminders.every((r) => !r.enabled), isTrue);

      await container
          .read(notificationSettingsProvider.notifier)
          .setEnabled('morning_mood', true);
      await container
          .read(notificationSettingsProvider.notifier)
          .setTime('morning_mood', const TimeOfDay(hour: 8, minute: 30));

      final updated = container
          .read(notificationSettingsProvider)
          .firstWhere((r) => r.id == 'morning_mood');
      expect(updated.enabled, isTrue);
      expect(updated.hour, 8);
      expect(updated.minute, 30);

      final next = NotificationSettingsNotifier.nextScheduledOccurrence(
        updated,
        from: DateTime(2026, 11, 26, 9, 0),
      );
      expect(next, DateTime(2026, 11, 27, 8, 30));
    });
  });

  group('ExercisesNotifier', () {
    test('cycles through reflection prompts', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final first = container.read(exercisesProvider).currentPrompt;
      container.read(exercisesProvider.notifier).nextPrompt();
      final second = container.read(exercisesProvider).currentPrompt;
      expect(second, isNot(first));
    });
  });
}
