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
  static const String broadcastTopic = 'mindspace_all';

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

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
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
    } catch (e) {
      debugPrint('NotificationService.initLocal error: $e');
    }
  }

  /// Requests OS notification permissions on Android 13+, iOS, and macOS.
  Future<bool> requestPermissions() async {
    await initLocal();
    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final androidGranted =
          await androidPlugin?.requestNotificationsPermission();

      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final iosGranted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      if (Firebase.apps.isNotEmpty) {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      return androidGranted ?? iosGranted ?? true;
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
      final scheduledDate = isWeekly
          ? _nextSundayAt(pref.hour, pref.minute)
          : _nextDailyAt(pref.hour, pref.minute);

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
    } catch (e) {
      debugPrint('NotificationService.syncReminder error: $e');
    }
  }

  /// Re-syncs all persisted reminders on app launch.
  Future<void> syncAllReminders(List<ReminderPreference> reminders) async {
    for (final item in reminders) {
      await syncReminder(item);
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
    }
  }

  /// Initializes Firebase Cloud Messaging, subscribes to broadcast topic, and syncs device token.
  Future<void> initPushMessaging() async {
    if (_pushInitialized || Firebase.apps.isEmpty) return;
    _pushInitialized = true;

    try {
      await initLocal();
      await requestPermissions();
      final messaging = FirebaseMessaging.instance;

      // Subscribe all devices to the broadcast topic for admin panel notifications.
      await messaging.subscribeToTopic(broadcastTopic);

      // Save current token for the signed-in user (if any) and listen for refreshes.
      await syncFcmTokenForCurrentUser();
      messaging.onTokenRefresh.listen((token) {
        if (kDebugMode) {
          debugPrint('FCM Token (refreshed): $token');
        }
        _saveTokenForUser(token);
      });

      // Render foreground FCM messages as visible notifications.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ??
            (message.data['title'] as String?) ??
            'Mindspace';
        final body = message.notification?.body ??
            (message.data['body'] as String?) ??
            '';
        if (body.isNotEmpty || message.notification != null) {
          showNotification(
            id: message.hashCode,
            title: title,
            body: body,
            payload: message.data['route'] as String?,
          );
        }
      });
    } catch (e) {
      debugPrint('NotificationService.initPushMessaging error: $e');
    }
  }

  /// Saves the device's FCM token to `users/{uid}` in Firestore when signed in.
  Future<void> syncFcmTokenForCurrentUser() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        if (kDebugMode) {
          debugPrint('FCM Token: $token');
        }
        await _saveTokenForUser(token);
      }
    } catch (e) {
      debugPrint('NotificationService.syncFcmToken error: $e');
    }
  }

  Future<void> _saveTokenForUser(String token) async {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {
          'fcmToken': token,
          'fcmUpdatedAtMs': DateTime.now().millisecondsSinceEpoch,
          'platform': defaultTargetPlatform.name,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('NotificationService._saveTokenForUser error: $e');
    }
  }

  tz.TZDateTime _nextDailyAt(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextSundayAt(int hour, int minute) {
    var scheduled = _nextDailyAt(hour, minute);
    while (scheduled.weekday != DateTime.sunday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
