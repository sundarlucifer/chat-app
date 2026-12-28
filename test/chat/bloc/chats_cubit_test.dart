import 'dart:async';

import 'package:chat_app/chat/bloc/chats_cubit.dart';
import 'package:chat_app/chat/bloc/chats_state.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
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
  late MockFriendsRepository friends;
  late StreamController<List<ChatSummary>?> cache;

  setUp(() {
    messages = MockMessagesRepository();
    friends = MockFriendsRepository();
    cache = StreamController();
    when(messages.watchChats).thenAnswer((_) => cache.stream);
  });

  ChatsCubit create() {
    final cubit = ChatsCubit(messages: messages, friends: friends);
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

  test('names a friend from the friend list, which wins', () async {
    final lists = StreamController<FriendLists?>();
    when(friends.watchLists).thenAnswer((_) => lists.stream);
    final cubit = create();
    final unnamed = ChatSummary(
      peerId: 'dana',
      peerName: null,
      lastMessage: chats.single.lastMessage,
    );
    cache.add([...chats, unnamed]);
    await pumpEventQueue();
    List<String?> names() => [
      for (final chat in (cubit.state as ChatsLoaded).chats) chat.peerName,
    ];
    expect(names(), ['Sam Rio', null]);

    lists.add(
      const FriendLists(
        friends: [
          FriendUser(id: 'sam', username: 'sam', displayName: 'Sam R.'),
          FriendUser(id: 'dana', username: 'dana', displayName: 'Dana Kim'),
        ],
      ),
    );
    await pumpEventQueue();
    expect(names(), ['Sam R.', 'Dana Kim']);

    lists.add(const FriendLists());
    await pumpEventQueue();
    expect(names(), ['Sam Rio', null]);
  });

  test('keeps the unread count of a chat it names', () async {
    final cubit = create();
    final unread = ChatSummary(
      peerId: 'sam',
      peerName: 'Sam Rio',
      lastMessage: chats.single.lastMessage,
      unreadCount: 3,
    );
    cache.add([unread]);
    await pumpEventQueue();

    expect(cubit.state, ChatsLoaded([unread]));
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
