import 'dart:convert';

import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lock_screen_version/lock_screen_version.dart';

/// The notifications that pushes become (PRD 3.5). Android only.
class NotificationRepository {
  new(
    this._plugin,
    this._lockScreen, {
    required this._signedInUserId,
    this._wait = Future<void>.delayed,
    this._logger = const AppLogger(),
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

  static const _publicAttempts = 10;
  static const _publicRetryDelay = Duration(milliseconds: 100);

  final AndroidFlutterLocalNotificationsPlugin _plugin;
  final LockScreenVersion _lockScreen;
  final Future<String?> Function() _signedInUserId;
  final Future<void> Function(Duration) _wait;
  final AppLogger _logger;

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

  /// Creates the channels, which the system settings list from then on.
  Future<void> createChannels() => _logFailure(() async {
    await _plugin.createNotificationChannel(_messages);
    await _plugin.createNotificationChannel(_friendRequests);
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
