import 'dart:async';

import 'package:chat_app/chat/bloc/chat_cubit.dart';
import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';

void main() {
  const sam = FriendUser(id: 'sam', username: 'sam_r', displayName: 'Sam Rio');
  final message = ChatMessage(
    id: 'm1',
    conversationId: 'c',
    senderId: 'sam',
    body: 'hi',
    status: MessageStatus.sent,
    createdAt: DateTime(2026, 5, 4, 9, 30),
  );

  late MockMessagesRepository messages;
  late MockFriendsRepository friends;
  late StreamController<List<ChatMessage>> chat;
  late StreamController<FriendLists?> lists;

  setUp(() {
    messages = MockMessagesRepository();
    friends = MockFriendsRepository();
    chat = StreamController();
    lists = StreamController();
    when(() => messages.watchMessages('sam')).thenAnswer((_) => chat.stream);
    when(friends.watchLists).thenAnswer((_) => lists.stream);
  });

  ChatCubit create() {
    final cubit = ChatCubit(
      messages: messages,
      friends: friends,
      peerId: 'sam',
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('is loading until the cache has been read', () {
    expect(create().state, const ChatState());
  });

  test('shows the cached messages and the friend name', () async {
    final cubit = create();

    lists.add(const FriendLists(friends: [sam]));
    chat.add([message]);
    await pumpEventQueue();

    expect(cubit.state, ChatState(peerName: 'Sam Rio', messages: [message]));
  });

  test('keeps the name when the peer is no longer listed', () async {
    final cubit = create();

    lists
      ..add(const FriendLists(friends: [sam]))
      ..add(const FriendLists())
      ..add(null);
    await pumpEventQueue();

    expect(cubit.state.peerName, 'Sam Rio');
  });

  test('sends nothing by being opened', () async {
    create();
    chat.add(const []);
    await pumpEventQueue();

    verify(() => messages.watchMessages('sam')).called(1);
    verify(() => messages.watchPeerName('sam')).called(1);
    verifyNoMoreInteractions(messages);
  });

  test('sends to the peer of the chat', () async {
    when(() => messages.send('sam', 'hi')).thenAnswer((_) async {});

    expect(await create().send('hi'), isTrue);

    verify(() => messages.send('sam', 'hi')).called(1);
  });

  test('shows the cached name of a peer who is not a friend', () async {
    when(() => messages.watchPeerName('sam'))
        .thenAnswer((_) => Stream.value('Sam R.'));
    when(() => messages.send('sam', 'hi', peerName: 'Sam R.'))
        .thenAnswer((_) async {});
    final cubit = create();
    lists.add(const FriendLists());
    await pumpEventQueue();

    expect(cubit.state.peerName, 'Sam R.');
    expect(await cubit.send('hi'), isTrue);
    verify(() => messages.send('sam', 'hi', peerName: 'Sam R.')).called(1);
  });

  test('reports a message that could not be queued', () async {
    when(() => messages.send('sam', 'hi')).thenThrow(StateError('disk'));

    expect(await create().send('hi'), isFalse);
  });

  test('discards an unsent message', () async {
    when(() => messages.discard('m1')).thenAnswer((_) async {});

    await create().discard('m1');

    verify(() => messages.discard('m1')).called(1);
  });

  test('survives a discard that fails', () async {
    when(() => messages.discard('m1')).thenThrow(StateError('disk'));

    await expectLater(create().discard('m1'), completes);
  });

  test('stops listening when closed', () async {
    final cubit = ChatCubit(
      messages: messages,
      friends: friends,
      peerId: 'sam',
    );

    await cubit.close();

    expect(chat.hasListener, isFalse);
    expect(lists.hasListener, isFalse);
  });
}
