import 'dart:convert';

import 'package:chat_app/push/data/notification_tap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String payload(String type, {String name = 'Sam Rio'}) => jsonEncode({
    'type': type,
    'recipient_id': 'me',
    'sender_id': 'sam',
    'sender_name': name,
    'conversation_id': 'c',
  });

  test('a message opens the chat with its sender', () {
    expect(
      NotificationTap.tryParse(payload('message')),
      const MessageTap(
        recipientId: 'me',
        senderId: 'sam',
        senderName: 'Sam Rio',
      ),
    );
  });

  test('a sender with no name gives none', () {
    expect(
      NotificationTap.tryParse(payload('message', name: '')),
      const MessageTap(recipientId: 'me', senderId: 'sam'),
    );
  });

  test('a friend request or acceptance opens the Friends tab', () {
    for (final type in ['friend_request', 'friend_accepted']) {
      expect(
        NotificationTap.tryParse(payload(type)),
        const FriendTap(recipientId: 'me'),
      );
    }
  });

  test('anything else is no tap', () {
    for (final value in [null, '', 'x', '[]', '{}', payload('other')]) {
      expect(NotificationTap.tryParse(value), isNull, reason: '$value');
    }
  });
}
