import 'dart:ui';

import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/data/supabase_backend.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lock_screen_version/lock_screen_version.dart';

/// Creates the notification channels, and has pushes that arrive while the app
/// is not in the foreground shown as notifications. Those that arrive in the
/// foreground go to `PushRepository.watchForegroundPushes` instead (PRD 3.5).
Future<void> startNotifications() async {
  // A browser build has no push (Q78).
  if (kIsWeb) return;
  FirebaseMessaging.onBackgroundMessage(showBackgroundPush);
  await createNotificationRepository().createChannels();
}

/// Runs in an isolate of its own, which shares nothing with the app's.
@pragma('vm:entry-point')
Future<void> showBackgroundPush(RemoteMessage message) async {
  DartPluginRegistrant.ensureInitialized();
  await createNotificationRepository().show(message.data);
}

/// The notifications of this device, in the app or in the background isolate.
NotificationRepository createNotificationRepository() => NotificationRepository(
  AndroidFlutterLocalNotificationsPlugin(),
  const LockScreenVersion(),
  signedInUserId: () => storedUserId(AppConfig.fromEnvironment().supabaseUrl),
  sdkVersion: () async => (await DeviceInfoPlugin().androidInfo).version.sdkInt,
  supported: !kIsWeb,
);
