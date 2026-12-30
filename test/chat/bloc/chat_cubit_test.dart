import 'dart:async';

import 'package:chat_app/chat/bloc/chat_cubit.dart';
import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';
import '../../helpers/mock_notification_repository.dart';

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

  const whole = ChatHistory(fetched: true, hasOlder: false);
  const more = ChatHistory(fetched: true, hasOlder: true);

  late MockMessagesRepository messages;
  late MockFriendsRepository friends;
  late MockNotificationRepository notifications;
  late StreamController<List<ChatMessage>> chat;
  late StreamController<FriendLists?> lists;
  late StreamController<ChatHistory> history;

  setUp(() {
    messages = MockMessagesRepository();
    friends = MockFriendsRepository();
    notifications = MockNotificationRepository();
    chat = StreamController();
    lists = StreamController();
    history = StreamController();
    when(() => messages.watchHistory('sam')).thenAnswer((_) => history.stream);
    when(() => messages.watchMessages('sam')).thenAnswer((_) => chat.stream);
    when(friends.watchLists).thenAnswer((_) => lists.stream);
  });

  ChatCubit create() {
    final cubit = ChatCubit(
      messages: messages,
      friends: friends,
      notifications: notifications,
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

    expect(
      cubit.state,
      ChatState(
        peerName: 'Sam Rio',
        peerUsername: sam.username,
        friend: sam,
        isFriend: true,
        messages: [message],
      ),
    );
    expect(cubit.state.isLoading, isFalse);
  });

  test("follows the other person's read pointer", () async {
    final pointer = StreamController<int>();
    addTearDown(pointer.close);
    when(() => messages.watchPeerReadSeq('sam'))
        .thenAnswer((_) => pointer.stream);
    final cubit = create();

    pointer.add(3);
    await pumpEventQueue();
    expect(cubit.state.peerReadSeq, 3);

    pointer.add(5);
    await pumpEventQueue();
    expect(cubit.state.peerReadSeq, 5);
  });

  test('is not read-only before the cached lists are known', () async {
    final cubit = create();

    lists.add(null);
    await pumpEventQueue();

    expect(cubit.state.isReadOnly, isFalse);
    expect(cubit.state.isFriend, isNull);
  });

  test('turns read-only and back as the friendship goes and comes', () async {
    final cubit = create();
    Future<void> add(FriendLists? value) {
      lists.add(value);
      return pumpEventQueue();
    }

    await add(const FriendLists(friends: [sam]));
    expect(cubit.state.isReadOnly, isFalse);
    expect(cubit.state.friend, sam);

    await add(const FriendLists());
    expect(cubit.state.isReadOnly, isTrue);

    // Signed out, which says nothing about the friendship.
    await add(null);
    expect(cubit.state.isReadOnly, isTrue);

    await add(const FriendLists(friends: [sam]));
    expect(cubit.state.isReadOnly, isFalse);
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

  test('is loading an empty chat that has not been fetched', () async {
    final cubit = create();

    chat.add(const []);
    await pumpEventQueue();
    expect(cubit.state.isLoading, isTrue);

    history.add(const ChatHistory(fetched: false, hasOlder: false));
    await pumpEventQueue();
    expect(cubit.state.isLoading, isTrue);

    history.add(whole);
    await pumpEventQueue();
    expect(cubit.state.isLoading, isFalse);
  });

  test('shows what is cached of a chat that has not been fetched', () async {
    final cubit = create();

    chat.add([message]);
    await pumpEventQueue();

    expect(cubit.state.isLoading, isFalse);
  });

  group('older messages', () {
    Future<ChatCubit> opened(ChatHistory cached) async {
      final cubit = create();
      chat.add([message]);
      history.add(cached);
      await pumpEventQueue();
      return cubit;
    }

    test('are fetched once at a time', () async {
      final answer = Completer<void>();
      when(() => messages.loadOlder('sam')).thenAnswer((_) => answer.future);
      final cubit = await opened(more);

      final first = cubit.loadOlder();
      await cubit.loadOlder();
      expect(cubit.state.older, OlderMessages.loading);

      answer.complete();
      await first;

      expect(cubit.state.older, OlderMessages.idle);
      verify(() => messages.loadOlder('sam')).called(1);
    });

    test('are not asked for when there are none', () async {
      final cubit = await opened(whole);

      await cubit.loadOlder();

      verifyNever(() => messages.loadOlder(any()));
    });

    test('are asked for again only by a retry after failing', () async {
      when(() => messages.loadOlder('sam'))
          .thenAnswer((_) async => throw const NetworkException());
      final cubit = await opened(more);

      await cubit.loadOlder();
      await cubit.loadOlder();

      expect(cubit.state.older, OlderMessages.failed);
      verify(() => messages.loadOlder('sam')).called(1);

      when(() => messages.loadOlder('sam')).thenAnswer((_) async {});
      await cubit.retryOlder();

      expect(cubit.state.older, OlderMessages.idle);
      verify(() => messages.loadOlder('sam')).called(1);
    });

    test('are not retried unless they failed', () async {
      final cubit = await opened(more);

      await cubit.retryOlder();

      verifyNever(() => messages.loadOlder(any()));
    });

    test('that arrive after closing change nothing', () async {
      final answer = Completer<void>();
      when(() => messages.loadOlder('sam')).thenAnswer((_) => answer.future);
      final cubit = await opened(more);
      final load = cubit.loadOlder();

      await cubit.close();
      answer.complete();

      await expectLater(load, completes);
    });
  });

  group('marking as read', () {
    test('marks nothing at the bottom while not in view', () {
      create().atBottom(3);
      verifyNever(() => messages.markRead(any(), any()));
    });

    test('marks once both in view and at the bottom', () {
      create()
        ..atBottom(3)
        ..setInView(value: true);

      verify(() => messages.markRead('sam', 3)).called(1);
    });

    test('marks a new message at the bottom, once', () {
      create()
        ..setInView(value: true)
        ..atBottom(3)
        ..atBottom(3)
        ..atBottom(4);

      verify(() => messages.markRead('sam', 3)).called(1);
      verify(() => messages.markRead('sam', 4)).called(1);
    });

    test('marks nothing while scrolled up or out of view', () {
      create()
        ..setInView(value: true)
        ..atBottom(null)
        ..setInView(value: false)
        ..atBottom(3);

      verifyNever(() => messages.markRead(any(), any()));
    });

    test('tries again on coming back into view or to the bottom', () {
      create()
        ..setInView(value: true)
        ..atBottom(3)
        ..setInView(value: false)
        ..setInView(value: true)
        ..atBottom(null)
        ..atBottom(3);

      verify(() => messages.markRead('sam', 3)).called(3);
    });
  });

  test('sends nothing by being opened', () async {
    create();
    chat.add(const []);
    await pumpEventQueue();

    verify(() => messages.watchMessages('sam')).called(1);
    verify(() => messages.watchPeer('sam')).called(1);
    verify(() => messages.watchHistory('sam')).called(1);
    verify(() => messages.watchPeerReadSeq('sam')).called(1);
    verifyNoMoreInteractions(messages);
  });

  test('sends to the peer of the chat', () async {
    when(() => messages.send('sam', 'hi')).thenAnswer((_) async {});

    expect(await create().send('hi'), isTrue);

    verify(() => messages.send('sam', 'hi')).called(1);
  });

  test('shows the cached name of a peer who is not a friend', () async {
    when(
      () => messages.watchPeer('sam'),
    ).thenAnswer((_) => Stream.value((name: 'Sam R.', username: 'sam_cached')));
    when(
      () => messages.send(
        'sam',
        'hi',
        peerName: 'Sam R.',
        peerUsername: 'sam_cached',
      ),
    ).thenAnswer((_) async {});
    final cubit = create();
    lists.add(const FriendLists());
    await pumpEventQueue();

    expect(cubit.state.peerName, 'Sam R.');
    expect(cubit.state.peerUsername, 'sam_cached');
    expect(await cubit.send('hi'), isTrue);
    verify(
      () => messages.send(
        'sam',
        'hi',
        peerName: 'Sam R.',
        peerUsername: 'sam_cached',
      ),
    ).called(1);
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

  test('starts with the name it was opened with', () {
    final cubit = ChatCubit(
      messages: messages,
      friends: friends,
      notifications: notifications,
      peerId: 'sam',
      peerName: 'Sam Rio',
    );
    addTearDown(cubit.close);

    expect(cubit.state.peerName, 'Sam Rio');
  });

  test('cancels the notification each time the chat comes on screen', () {
    when(() => messages.conversationIdWith('sam')).thenReturn('c');
    final cubit = create()
      ..setOnScreen(value: true)
      ..setOnScreen(value: true);
    verify(() => notifications.cancelChat('c')).called(1);

    cubit
      ..setOnScreen(value: false)
      ..setOnScreen(value: true);

    verify(() => notifications.cancelChat('c')).called(1);
  });

  test('cancels nothing for a friend with no conversation', () {
    create().setOnScreen(value: true);

    verifyNever(() => notifications.cancelChat(any()));
  });

  test('stops listening when closed', () async {
    final cubit = ChatCubit(
      messages: messages,
      friends: friends,
      notifications: notifications,
      peerId: 'sam',
    );

    await cubit.close();

    expect(chat.hasListener, isFalse);
    expect(history.hasListener, isFalse);
    expect(lists.hasListener, isFalse);
  });

  group('opened with a name, by a notification', () {
    ChatCubit fromNotification() {
      final cubit = ChatCubit(
        messages: messages,
        friends: friends,
        notifications: notifications,
        peerId: 'sam',
        peerName: 'Sam Rio',
      );
      addTearDown(cubit.close);
      return cubit;
    }

    setUp(() => when(friends.refresh).thenAnswer((_) async {}));

    test('fetches the lists when the cached ones lack them', () async {
      final cubit = fromNotification();

      lists.add(const FriendLists());
      await pumpEventQueue();
      expect(cubit.state.isFriend, isNull);
      verify(friends.refresh).called(1);

      lists.add(const FriendLists(friends: [sam]));
      await pumpEventQueue();
      expect(cubit.state.isFriend, isTrue);
    });

    test('turns read-only if later lists lack them too', () async {
      final cubit = fromNotification();

      lists
        ..add(const FriendLists())
        ..add(const FriendLists());
      await pumpEventQueue();

      expect(cubit.state.isReadOnly, isTrue);
      verify(friends.refresh).called(1);
    });

    test('takes the first lists after none were cached', () async {
      final cubit = fromNotification();

      lists
        ..add(null)
        ..add(const FriendLists());
      await pumpEventQueue();

      expect(cubit.state.isReadOnly, isTrue);
    });

    test('stays writable when the lists cannot be fetched', () async {
      when(friends.refresh)
          .thenAnswer((_) async => throw const NetworkException());
      final cubit = fromNotification();

      lists.add(const FriendLists());
      await pumpEventQueue();

      expect(cubit.state.isReadOnly, isFalse);
    });

    test('fetches nothing when the cached lists have them', () async {
      final cubit = fromNotification();

      lists.add(const FriendLists(friends: [sam]));
      await pumpEventQueue();

      expect(cubit.state.isFriend, isTrue);
      verifyNever(friends.refresh);
    });
  });
}
