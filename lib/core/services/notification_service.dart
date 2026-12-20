import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/profile/providers/notification_settings_provider.dart';

/// Top-level background handler required by Firebase Cloud Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Manages local scheduled reminders and Firebase Cloud Messaging (FCM) push notifications.
class NotificationService {
  static const String _remindersChannelId = 'mindspace_reminders';
  static const String _remindersChannelName = 'Wellness Reminders';
  static const String _pushChannelId = 'mindspace_push';
  static const String _pushChannelName = 'Mindspace Updates';
  static const _broadcastTopic = 'mindspace_all';
  static const _requestTimeout = Duration(seconds: 10);

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _pushInitialized = false;

  static const Map<String, int> _reminderIds = {
    'morning_mood': 101,
    'evening_journal': 102,
    'sleep_tracking': 103,
    'weekly_review': 104,
  };

  /// Initializes timezone database and local notification channels.
  Future<void> initLocal() async {
    if (_initialized) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _plugin.initialize(settings: settings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _remindersChannelId,
          _remindersChannelName,
          description: 'Scheduled mood, journal, and sleep check-in reminders',
          importance: Importance.defaultImportance,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _pushChannelId,
          _pushChannelName,
          description: 'Custom announcements and wellness updates',
          importance: Importance.high,
        ),
      );

      _initialized = true;
    } on MissingPluginException {
      // Safe no-op in unit/widget tests without platform channels.
    } catch (_) {
      if (kDebugMode) debugPrint('Could not initialize local notifications.');
    }
  }

  /// Requests OS notification permissions on Android 13+, iOS, and macOS.
  Future<bool> requestPermissions() async {
    await initLocal();
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        return await androidPlugin.requestNotificationsPermission() ?? true;
      }

      final iosPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (iosPlugin != null) {
        return await iosPlugin.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
      }

      if (Firebase.apps.isNotEmpty) {
        final settings = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        return settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      }

      return true;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Schedules or cancels a single [ReminderPreference].
  Future<void> syncReminder(ReminderPreference pref) async {
    await initLocal();
    if (!_initialized) return;

    final id = _reminderIds[pref.id] ?? pref.id.hashCode;
    try {
      if (!pref.enabled) {
        await _plugin.cancel(id: id);
        return;
      }

      final isWeekly = pref.id == 'weekly_review';
      final scheduledDate = nextScheduledOccurrence(
        pref,
        from: tz.TZDateTime.now(tz.local),
      );

      await _plugin.zonedSchedule(
        id: id,
        title: pref.title,
        body: pref.subtitle,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _remindersChannelId,
            _remindersChannelName,
            channelDescription:
                'Scheduled mood, journal, and sleep check-in reminders',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: isWeekly
            ? DateTimeComponents.dayOfWeekAndTime
            : DateTimeComponents.time,
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (_) {
      if (kDebugMode) debugPrint('Could not update a scheduled reminder.');
    }
  }

  /// Displays an immediate notification (used for foreground FCM messages & test checks).
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await initLocal();
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _pushChannelId,
            _pushChannelName,
            channelDescription: 'Custom announcements and wellness updates',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } catch (_) {
      if (kDebugMode) debugPrint('Could not display a notification.');
    }
  }

  /// Initializes Firebase Cloud Messaging, subscribes to broadcast topic, and syncs device token.
  Future<void> initPushMessaging() async {
    if (_pushInitialized || Firebase.apps.isEmpty) return;
    _pushInitialized = true;

    try {
      await initLocal();
      final messaging = FirebaseMessaging.instance;

      messaging.onTokenRefresh.listen((token) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          unawaited(_saveTokenForUser(token, uid));
        }
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final dataTitle = message.data['title'];
        final dataBody = message.data['body'];
        final route = message.data['route'];
        final title =
            message.notification?.title ??
            (dataTitle is String ? dataTitle : 'Mindspace');
        final body =
            message.notification?.body ?? (dataBody is String ? dataBody : '');
        if (body.isNotEmpty || message.notification != null) {
          unawaited(
            showNotification(
              id: message.hashCode,
              title: title,
              body: body,
              payload: route is String ? route : null,
            ),
          );
        }
      });

      if (!await requestPermissions()) return;
      await Future.wait([
        messaging.subscribeToTopic(_broadcastTopic).timeout(_requestTimeout),
        syncFcmTokenForCurrentUser(),
      ]);
    } catch (_) {
      if (kDebugMode) debugPrint('Could not complete push notification setup.');
    }
  }

  /// Saves the device's FCM token to `users/{uid}` in Firestore when signed in.
  Future<void> syncFcmTokenForCurrentUser() async {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken().timeout(
        _requestTimeout,
      );
      if (token != null && token.isNotEmpty) {
        await _saveTokenForUser(token, uid);
      }
    } catch (_) {
      if (kDebugMode) debugPrint('Could not retrieve push registration.');
    }
  }

  Future<void> _saveTokenForUser(String token, String uid) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
            'fcmToken': token,
            'fcmUpdatedAtMs': DateTime.now().millisecondsSinceEpoch,
            'platform': defaultTargetPlatform.name,
          }, SetOptions(merge: true))
          .timeout(_requestTimeout);
    } catch (_) {
      if (kDebugMode) debugPrint('Could not save push registration.');
    }
  }

  DateTime? upcomingOccurrence(ReminderPreference reminder, DateTime now) {
    if (!_initialized || !reminder.enabled) return null;
    return nextScheduledOccurrence(
      reminder,
      from: tz.TZDateTime.from(now, tz.local),
    );
  }

  @visibleForTesting
  static tz.TZDateTime nextScheduledOccurrence(
    ReminderPreference reminder, {
    required tz.TZDateTime from,
  }) {
    final weekly = reminder.id == 'weekly_review';
    final daysUntilReminder = weekly ? DateTime.sunday - from.weekday : 0;
    tz.TZDateTime atReminderTime(int daysAhead) => tz.TZDateTime(
      from.location,
      from.year,
      from.month,
      from.day + daysAhead,
      reminder.hour,
      reminder.minute,
    );

    final candidate = atReminderTime(daysUntilReminder);
    return candidate.isAfter(from)
        ? candidate
        : atReminderTime(daysUntilReminder + (weekly ? 7 : 1));
  }
}
