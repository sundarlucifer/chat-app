import 'dart:async';
import 'dart:convert';

import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lock_screen_version/lock_screen_version.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The notifications that pushes become, and the permission to show them
/// (PRD 3.5). Android only.
class NotificationRepository {
  new(
    this._plugin,
    this._lockScreen, {
    required this._signedInUserId,
    required this._sdkVersion,
    this._wait = Future<void>.delayed,
    this._logger = const AppLogger(),
    this._supported = true,
  });

  /// A drawable of the Android app, kept from resource shrinking by
  /// `res/raw/keep.xml`.
  static const _icon = 'ic_notification';

  static const _messages = AndroidNotificationChannel(
    'messages',
    'Messages',
    importance: Importance.high,
  );
  static const _friendRequests = AndroidNotificationChannel(
    'friend_requests',
    'Friend requests',
  );

  /// Device-wide, as the permission is: a log out keeps it.
  static const _explainedKey = 'notification_permission_explained';

  /// Android 13, the first version that asks for the permission.
  static const _askingSdkVersion = 33;

  static const _publicAttempts = 10;
  static const _publicRetryDelay = Duration(milliseconds: 100);

  final AndroidFlutterLocalNotificationsPlugin _plugin;
  final LockScreenVersion _lockScreen;
  final Future<String?> Function() _signedInUserId;
  final Future<int> Function() _sdkVersion;
  final Future<void> Function(Duration) _wait;
  final AppLogger _logger;

  /// False in a browser build, which has no notifications (Q78).
  final bool _supported;

  /// The Android ID of the notification under [tag]. A chat's tag is its
  /// conversation ID, which gives the ID to cancel it by.
  ///
  /// Each tag needs its own, because the plugin tells the tap intents of two
  /// notifications apart by ID alone. FNV-1a, cut to a positive 32-bit int.
  static int idFor(String tag) {
    var hash = 0x811c9dc5;
    for (final unit in tag.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  /// The taps on notifications, starting with the one that started the app.
  /// Listen once: a later listener takes the taps over from the first.
  Stream<NotificationTap> watchTaps() {
    final taps = StreamController<NotificationTap>();
    void add(NotificationResponse? response) {
      final tap = NotificationTap.tryParse(response?.payload);
      if (tap != null && !taps.isClosed) taps.add(tap);
    }

    taps.onListen = () {
      if (!_supported) return;
      unawaited(
        _logFailure(() async {
          await _plugin.initialize(
            settings: const AndroidInitializationSettings(_icon),
            onDidReceiveNotificationResponse: add,
          );
          final launch = await _plugin.getNotificationAppLaunchDetails();
          if (launch?.didNotificationLaunchApp ?? false) {
            add(launch!.notificationResponse);
          }
        }),
      );
    };
    return taps.stream;
  }

  /// Cancels the notification of the chat [conversationId], if one is up.
  Future<void> cancelChat(String conversationId) => _logFailure(() async {
    if (!_supported) return;
    await _plugin.cancel(id: idFor(conversationId), tag: conversationId);
  });

  /// Creates the channels, which the system settings list from then on.
  Future<void> createChannels() => _logFailure(() async {
    await _plugin.createNotificationChannel(_messages);
    await _plugin.createNotificationChannel(_friendRequests);
  });

  /// Whether to explain the permission before asking for it: on Android 13+,
  /// with notifications off, and only until [markExplained] (Q26, Q64).
  Future<bool> shouldExplain() async {
    var explain = false;
    await _logFailure(() async {
      if (!_supported || await _sdkVersion() < _askingSdkVersion) return;
      final preferences = await SharedPreferences.getInstance();
      if (preferences.getBool(_explainedKey) ?? false) return;
      if (await _plugin.areNotificationsEnabled() ?? true) {
        // Allowed already, so turning them off later is not a reason to ask.
        await preferences.setBool(_explainedKey, true);
        return;
      }
      explain = true;
    });
    return explain;
  }

  /// Ends the one ask: [shouldExplain] is false from now on.
  Future<void> markExplained() => _logFailure(() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_explainedKey, true);
  });

  /// Shows the system's permission prompt, and waits for the answer.
  Future<void> requestPermission() => _logFailure(() async {
    if (!_supported) return;
    await _plugin.requestNotificationsPermission();
  });

  /// Whether notifications are off for the app, on any Android version.
  Future<bool> areOff() async {
    var off = false;
    await _logFailure(() async {
      if (!_supported) return;
      off = !(await _plugin.areNotificationsEnabled() ?? true);
    });
    return off;
  }

  /// Opens the system's notification settings of the app.
  Future<void> openSettings() => _logFailure(() async {
    if (!_supported) return;
    await _plugin.openAppNotificationSettings();
  });

  /// Shows the notification for a push's [data], if it is for the signed-in
  /// account. Logs a failure instead of throwing it.
  Future<void> show(Map<String, dynamic> data) => _logFailure(() async {
    final push = IncomingPush.tryParse(data);
    if (push == null || await _signedInUserId() != push.recipientId) return;

    final name = push.senderName.isEmpty ? 'Someone' : push.senderName;
    final (channel, title, publicTitle) = switch (push.type) {
      PushType.message => (_messages, name, 'New message'),
      PushType.friendRequest => (
        _friendRequests,
        '$name sent you a friend request',
        'Friend request',
      ),
      PushType.friendAccepted => (
        _friendRequests,
        '$name accepted your friend request',
        'Friend request',
      ),
    };
    // A chat has one notification, which the next message replaces. The data
    // has no event ID, so the time keeps friend notifications apart (Q28).
    final tag = push.type == PushType.message
        ? push.conversationId!
        : '${push.type.wireName}:${push.senderId}:'
              '${clock.now().microsecondsSinceEpoch}';
    final id = idFor(tag);

    await _plugin.show(
      id: id,
      title: title,
      body: push.text,
      notificationDetails: AndroidNotificationDetails(
        channel.id,
        channel.name,
        importance: channel.importance,
        priority: channel.importance == Importance.high
            ? Priority.high
            : Priority.defaultPriority,
        icon: _icon,
        color: AppTheme.notification,
        visibility: NotificationVisibility.private,
        tag: tag,
      ),
      // For tap routing.
      payload: jsonEncode({
        'type': push.type.wireName,
        'recipient_id': push.recipientId,
        'sender_id': push.senderId,
        'sender_name': push.senderName,
        'conversation_id': ?push.conversationId,
      }),
    );

    // Without it the lock screen still hides the content, behind Android's
    // own placeholder.
    for (var attempt = 1; attempt <= _publicAttempts; attempt++) {
      final applied = await _lockScreen.apply(
        id: id,
        tag: tag,
        title: title,
        text: push.text,
        publicTitle: publicTitle,
      );
      if (applied) return;
      if (attempt < _publicAttempts) await _wait(_publicRetryDelay);
    }
  });

  Future<void> _logFailure(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error, stackTrace) {
      _logger.log(
        LogEvent.pushNotificationFailed,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
