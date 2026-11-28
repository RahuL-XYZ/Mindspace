import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/notification_service.dart';
import 'settings_provider.dart';

class ReminderPreference {
  const ReminderPreference({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool enabled;
  final int hour;
  final int minute;

  TimeOfDay get timeOfDay => TimeOfDay(hour: hour, minute: minute);

  ReminderPreference copyWith({
    bool? enabled,
    int? hour,
    int? minute,
  }) {
    return ReminderPreference(
      id: id,
      title: title,
      subtitle: subtitle,
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }
}

/// Manages optional local reminder preferences (all off by default).
class NotificationSettingsNotifier extends Notifier<List<ReminderPreference>> {
  static const _defaults = [
    ReminderPreference(
      id: 'morning_mood',
      title: 'Morning Mood Check-in',
      subtitle: 'Gentle reminder to notice how you start the day',
      enabled: false,
      hour: 9,
      minute: 0,
    ),
    ReminderPreference(
      id: 'evening_journal',
      title: 'Evening Journal Reminder',
      subtitle: 'Wind down with a short daily reflection',
      enabled: false,
      hour: 20,
      minute: 0,
    ),
    ReminderPreference(
      id: 'sleep_tracking',
      title: 'Sleep Tracking Reminder',
      subtitle: 'Log your bedtime or review sleep habits',
      enabled: false,
      hour: 22,
      minute: 0,
    ),
    ReminderPreference(
      id: 'weekly_review',
      title: 'Weekly Progress Review',
      subtitle: 'Sunday check-in on your mood and trigger patterns',
      enabled: false,
      hour: 10,
      minute: 0,
    ),
  ];

  @override
  List<ReminderPreference> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return _defaults.map((item) {
      final enabled = prefs.getBool('notif_${item.id}_enabled') ?? item.enabled;
      final hour = prefs.getInt('notif_${item.id}_hour') ?? item.hour;
      final minute = prefs.getInt('notif_${item.id}_minute') ?? item.minute;
      return item.copyWith(enabled: enabled, hour: hour, minute: minute);
    }).toList();
  }

  Future<void> setEnabled(String id, bool value) async {
    final notificationService = ref.read(notificationServiceProvider);
    if (value) {
      await notificationService.requestPermissions();
    }
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool('notif_${id}_enabled', value);
    state = [
      for (final item in state)
        if (item.id == id) item.copyWith(enabled: value) else item,
    ];
    final updated = state.firstWhere((e) => e.id == id);
    await notificationService.syncReminder(updated);
  }

  Future<void> setTime(String id, TimeOfDay time) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt('notif_${id}_hour', time.hour);
    await prefs.setInt('notif_${id}_minute', time.minute);
    state = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(hour: time.hour, minute: time.minute)
        else
          item,
    ];
    final updated = state.firstWhere((e) => e.id == id);
    await ref.read(notificationServiceProvider).syncReminder(updated);
  }

  /// Computes the next wall-clock occurrence for a reminder after [from].
  static DateTime nextScheduledOccurrence(
    ReminderPreference pref, {
    DateTime? from,
  }) {
    final now = from ?? DateTime.now();
    var candidate = DateTime(
      now.year,
      now.month,
      now.day,
      pref.hour,
      pref.minute,
    );
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, List<ReminderPreference>>(
  NotificationSettingsNotifier.new,
);
