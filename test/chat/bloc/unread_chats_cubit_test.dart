import 'dart:async';

import 'package:chat_app/chat/bloc/unread_chats_cubit.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_messages_repository.dart';

void main() {
  ChatSummary chat(String peerId, int unreadCount) => ChatSummary(
    peerId: peerId,
    peerName: peerId,
    unreadCount: unreadCount,
    lastMessage: ChatMessage(
      id: peerId,
      conversationId: peerId,
      senderId: peerId,
      body: 'hi',
      status: MessageStatus.sent,
      createdAt: DateTime(2026, 5, 4),
    ),
  );

  test('counts the chats with unread messages, following the cache', () async {
    final messages = MockMessagesRepository();
    final cache = StreamController<List<ChatSummary>?>();
    addTearDown(cache.close);
    when(messages.watchChats).thenAnswer((_) => cache.stream);
    final cubit = UnreadChatsCubit(messages);
    addTearDown(cubit.close);
    expect(cubit.state, 0);

    Future<int> after(List<ChatSummary>? chats) async {
      cache.add(chats);
      await pumpEventQueue();
      return cubit.state;
    }

    expect(await after([chat('sam', 3), chat('dana', 0), chat('ines', 1)]), 2);
    expect(await after([chat('sam', 0), chat('ines', 1)]), 1);
    expect(await after(null), 0);
  });
}
