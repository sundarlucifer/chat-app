import 'dart:convert';

import 'package:chat_app/push/data/incoming_push.dart';
import 'package:equatable/equatable.dart';

/// A tapped notification, read back from what it was shown with (Q28).
sealed class NotificationTap extends Equatable {
  const new({required this.recipientId});

  /// The account the notification was for.
  final String recipientId;

  /// The tap on the in-app notification of [push] (Q83).
  static NotificationTap of(IncomingPush push) => switch (push.type) {
    PushType.message => MessageTap(
      recipientId: push.recipientId,
      senderId: push.senderId,
      senderName: push.senderName.isEmpty ? null : push.senderName,
    ),
    PushType.friendRequest ||
    PushType.friendAccepted => FriendTap(recipientId: push.recipientId),
  };

  /// The tap in [payload], or null if it is not one.
  static NotificationTap? tryParse(String? payload) {
    if (payload == null) return null;
    final Object? data;
    try {
      data = jsonDecode(payload);
    } on FormatException {
      return null;
    }
    if (data case {
      'type': final String type,
      'recipient_id': final String recipientId,
      'sender_id': final String senderId,
    }) {
      if (type == PushType.friendRequest.wireName ||
          type == PushType.friendAccepted.wireName) {
        return FriendTap(recipientId: recipientId);
      }
      if (type == PushType.message.wireName) {
        final name = data['sender_name'];
        return MessageTap(
          recipientId: recipientId,
          senderId: senderId,
          senderName: name is String && name.isNotEmpty ? name : null,
        );
      }
    }
    return null;
  }
}

/// Opens the chat with [senderId].
final class MessageTap extends NotificationTap {
  const new({
    required super.recipientId,
    required this.senderId,
    this.senderName,
  });

  final String senderId;

  /// Names the chat until the cache does.
  final String? senderName;

  @override
  List<Object?> get props => [recipientId, senderId, senderName];
}

/// A friend request or acceptance: opens the Friends tab.
final class FriendTap extends NotificationTap {
  const new({required super.recipientId});

  @override
  List<Object?> get props => [recipientId];
}
