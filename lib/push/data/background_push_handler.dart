import 'dart:ui';

import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/data/supabase_backend.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lock_screen_version/lock_screen_version.dart';

/// Creates the notification channels, and has pushes that arrive while the app
/// is not in the foreground shown as notifications. Nothing listens for those
/// that arrive in the foreground, so they show nothing (PRD 3.5).
Future<void> startNotifications() async {
  // A browser build has no push (Q78).
  if (kIsWeb) return;
  FirebaseMessaging.onBackgroundMessage(showBackgroundPush);
  await _notifications().createChannels();
}

/// Runs in an isolate of its own, which shares nothing with the app's.
@pragma('vm:entry-point')
Future<void> showBackgroundPush(RemoteMessage message) async {
  DartPluginRegistrant.ensureInitialized();
  await _notifications().show(message.data);
}

NotificationRepository _notifications() => NotificationRepository(
  AndroidFlutterLocalNotificationsPlugin(),
  const LockScreenVersion(),
  signedInUserId: () => storedUserId(AppConfig.fromEnvironment().supabaseUrl),
);
