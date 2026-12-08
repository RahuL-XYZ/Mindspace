import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/features/exercises/providers/exercises_provider.dart';
import 'package:mindspace/features/profile/providers/notification_settings_provider.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _ReminderService extends NotificationService {
  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> syncReminder(ReminderPreference pref) async {}
}

void main() {
  group('NotificationSettingsNotifier', () {
    test('defaults all reminders to off and persists changes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          notificationServiceProvider.overrideWithValue(_ReminderService()),
        ],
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

      container.invalidate(notificationSettingsProvider);
      final restored = container.read(notificationSettingsProvider).first;
      expect(restored.enabled, isTrue);
      expect(restored.timeOfDay, const TimeOfDay(hour: 8, minute: 30));
    });
  });

  test('daily and weekly reminders keep their local time across DST', () {
    tzdata.initializeTimeZones();
    final location = tz.getLocation('America/New_York');
    for (final (id, day, nextDay) in [
      ('morning_mood', 7, 8),
      ('weekly_review', 1, 8),
    ]) {
      final reminder = ReminderPreference(
        id: id,
        title: '',
        subtitle: '',
        enabled: true,
        hour: 8,
        minute: 30,
      );
      final next = NotificationService.nextScheduledOccurrence(
        reminder,
        from: tz.TZDateTime(location, 2026, 3, day, 9),
      );
      expect(next, tz.TZDateTime(location, 2026, 3, nextDay, 8, 30));
    }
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
