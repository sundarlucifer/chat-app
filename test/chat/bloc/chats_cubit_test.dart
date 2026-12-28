import 'dart:async';

import 'package:chat_app/chat/bloc/chats_cubit.dart';
import 'package:chat_app/chat/bloc/chats_state.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_messages_repository.dart';

void main() {
  final chats = [
    ChatSummary(
      peerId: 'sam',
      peerName: 'Sam Rio',
      lastMessage: ChatMessage(
        id: 'm1',
        conversationId: 'c',
        senderId: 'sam',
        body: 'hi',
        status: MessageStatus.sent,
        createdAt: DateTime(2026, 5, 4, 9, 30),
      ),
    ),
  ];
  final failure = Exception('down');

  late MockMessagesRepository messages;
  late StreamController<List<ChatSummary>?> cache;

  setUp(() {
    messages = MockMessagesRepository();
    cache = StreamController();
    when(messages.watchChats).thenAnswer((_) => cache.stream);
  });

  ChatsCubit create() {
    final cubit = ChatsCubit(messages);
    addTearDown(cubit.close);
    return cubit;
  }

  test('fetches when created and shows the cache', () async {
    final cubit = create();
    expect(cubit.state, const ChatsInitial());

    cache.add(chats);
    await pumpEventQueue();

    expect(cubit.state, ChatsLoaded(chats));
    verify(messages.refresh).called(1);
  });

  test('is loading with nothing cached', () async {
    final cubit = create();

    cache.add(null);
    await pumpEventQueue();

    expect(cubit.state, const ChatsLoading());
  });

  test('keeps the cached chats when the fetch fails', () async {
    final fetch = Completer<void>();
    when(messages.refresh).thenAnswer((_) => fetch.future);
    final cubit = create();
    cache.add(chats);
    await pumpEventQueue();

    fetch.completeError(failure);
    await pumpEventQueue();

    expect(cubit.state, ChatsLoaded(chats));
  });

  test('fails a first load, and loads again on retry', () async {
    final fetch = Completer<void>();
    when(messages.refresh).thenAnswer((_) => fetch.future);
    final cubit = create();
    cache.add(null);
    await pumpEventQueue();

    fetch.completeError(failure);
    await pumpEventQueue();
    expect(cubit.state, ChatsLoadFailed(AppErrorKind.of(failure)));

    when(messages.refresh).thenAnswer((_) async {});
    cubit.retry();
    expect(cubit.state, const ChatsLoading());
    cache.add(chats);
    await pumpEventQueue();

    expect(cubit.state, ChatsLoaded(chats));
    verify(messages.refresh).called(2);
  });

  test('reports a fetch that failed before the cache was read', () async {
    when(messages.refresh).thenAnswer((_) async => throw failure);
    final cubit = create();
    await pumpEventQueue();
    expect(cubit.state, const ChatsInitial());

    cache.add(null);
    await pumpEventQueue();

    expect(cubit.state, ChatsLoadFailed(AppErrorKind.of(failure)));
  });
}
