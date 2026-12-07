import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/database/hive_database.dart';
import 'core/services/notification_service.dart';
import 'features/profile/providers/settings_provider.dart';
import 'features/sync/providers/sync_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final prefs = await SharedPreferences.getInstance();
  await HiveDatabase.init(
    seedDefaultHabits: PersonalDataDeletionController.shouldSeedDefaultHabits(
      prefs,
    ),
  );

  final notificationService = NotificationService();
  await notificationService.initLocal();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        notificationServiceProvider.overrideWithValue(notificationService),
      ],
      child: const MindspaceApp(),
    ),
  );

  // Push registration can wait for connectivity while the app runs offline.
  unawaited(notificationService.initPushMessaging());
}
