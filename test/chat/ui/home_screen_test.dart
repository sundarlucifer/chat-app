import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/chat_screen.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';
import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';
import '../../helpers/mock_notification_repository.dart';
import '../../helpers/mock_push_repository.dart';

void main() {
  Future<void> pumpHome(
    WidgetTester tester, {
    Stream<FriendLists?>? lists,
    Stream<bool> hasNetwork = const Stream.empty(),
    MockFriendsRepository? friendsRepository,
    MockMessagesRepository? messagesRepository,
    MockPushRepository? pushRepository,
  }) async {
    final auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(auth.watchProfile).thenAnswer(
      (_) => Stream.value(
        const Profile(username: 'maya_p', displayName: 'Maya Patel'),
      ),
    );
    when(auth.refreshProfile).thenAnswer((_) async {});
    final friends = friendsRepository ?? MockFriendsRepository();
    final cached = lists?.asBroadcastStream();
    when(friends.watchLists).thenAnswer(
      (_) =>
          cached ??
          Stream.value(
            const FriendLists(
              friends: [
                FriendUser(
                  id: 'id-1',
                  username: 'dana_k',
                  displayName: 'Dana Kim',
                ),
              ],
            ),
          ),
    );
    when(friends.refresh).thenAnswer((_) async {});
    final connectivity = ConnectivityRepository(hasNetwork: hasNetwork);
    final messages = messagesRepository ?? MockMessagesRepository();
    when(() => messages.watchMessages('id-1'))
        .thenAnswer((_) => Stream.value(const []));
    addTearDown(connectivity.dispose);
    final router = createRouter(auth: auth, initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: auth),
          RepositoryProvider.value(value: connectivity),
          RepositoryProvider<FriendsRepository>.value(value: friends),
          RepositoryProvider<MessagesRepository>.value(value: messages),
          RepositoryProvider<PushRepository>.value(
            value: pushRepository ?? MockPushRepository(),
          ),
          RepositoryProvider<NotificationRepository>.value(
            value: MockNotificationRepository(),
          ),
        ],
        child: BlocProvider(
          create: (_) => ConnectivityCubit(connectivity),
          child: MaterialApp.router(
            theme: AppTheme.dark(),
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  Finder title(String text) => find.widgetWithText(AppBar, text);

  testWidgets('switches between the Chats and Friends tabs', (tester) async {
    await pumpHome(tester);
    expect(title('Chats'), findsOneWidget);

    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    expect(title('Friends'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.text('Dana Kim'), findsOneWidget);
  });

  testWidgets('opens the Friends tab from the empty chat list', (tester) async {
    await pumpHome(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Go to Friends'));
    await tester.pumpAndSettle();

    expect(title('Friends'), findsOneWidget);
  });

  testWidgets('opens the chat of a tapped row', (tester) async {
    final messages = MockMessagesRepository();
    when(messages.watchChats).thenAnswer(
      (_) => Stream.value([
        ChatSummary(
          peerId: 'id-1',
          peerName: 'Dana Kim',
          lastMessage: ChatMessage(
            id: 'm1',
            conversationId: 'c',
            senderId: 'id-1',
            body: 'hello',
            status: MessageStatus.sent,
            createdAt: DateTime(2026, 5, 4),
          ),
        ),
      ]),
    );
    await pumpHome(tester, messagesRepository: messages);
    await tester.pumpAndSettle();

    await tester.tap(find.text('hello'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('refreshes on a remote change and when the network returns', (
    tester,
  ) async {
    final friends = MockFriendsRepository();
    final changes = StreamController<void>.broadcast();
    final network = StreamController<bool>();
    addTearDown(changes.close);
    addTearDown(network.close);
    when(friends.watchRemoteChanges).thenAnswer((_) => changes.stream);
    await pumpHome(
      tester,
      friendsRepository: friends,
      hasNetwork: network.stream,
    );
    await tester.pump();
    verify(friends.refresh).called(1);

    changes.add(null);
    await tester.pump();
    verify(friends.refresh).called(1);

    network
      ..add(false)
      ..add(true);
    await tester.pump();
    verify(friends.refresh).called(1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sends the queue before fetching, on open and on a new message', (
    tester,
  ) async {
    final friends = MockFriendsRepository();
    final messages = MockMessagesRepository();
    final changes = StreamController<void>.broadcast();
    addTearDown(changes.close);
    when(messages.watchRemoteChanges).thenAnswer((_) => changes.stream);
    await pumpHome(
      tester,
      friendsRepository: friends,
      messagesRepository: messages,
    );
    await tester.pump();
    verifyInOrder([messages.flush, friends.refresh, messages.refresh]);

    changes.add(null);
    await tester.pump();
    verifyInOrder([messages.flush, friends.refresh, messages.refresh]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('registers for push on open and on a new token', (tester) async {
    final push = MockPushRepository();
    var runs = 0;
    when(push.registration).thenReturn(() async => runs++);
    final refreshes = StreamController<void>.broadcast();
    addTearDown(refreshes.close);
    when(push.watchTokenRefresh).thenAnswer((_) => refreshes.stream);
    await pumpHome(tester, pushRepository: push);
    await tester.pump();
    expect(runs, 1);

    refreshes.add(null);
    await tester.pump();
    expect(runs, 2);
    // One step for the whole session, so that it remembers its token.
    verify(push.registration).called(1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opens Settings from Chats and comes back', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(title('Settings'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(title('Chats'), findsOneWidget);
  });

  testWidgets('opens a chat from a friend row and comes back', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dana Kim'));
    await tester.pumpAndSettle();
    expect(title('Dana Kim'), findsOneWidget);
    expect(find.text('Say hi'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(title('Friends'), findsOneWidget);
  });

  testWidgets('shows the banner in a chat while offline', (tester) async {
    final network = StreamController<bool>();
    addTearDown(network.close);
    await pumpHome(tester, hasNetwork: network.stream);
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dana Kim'));
    await tester.pumpAndSettle();

    network.add(false);
    await tester.pump();
    await tester.pump();
    expect(find.text('No connection'), findsOneWidget);

    // Ends the retry timer.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opens Add friend from Friends and comes back', (tester) async {
    await pumpHome(tester);
    expect(find.byTooltip('Add friend'), findsNothing);
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add friend'));
    await tester.pumpAndSettle();
    expect(title('Add friend'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(title('Friends'), findsOneWidget);
  });

  testWidgets('badges the Friends tab with the incoming requests', (
    tester,
  ) async {
    final lists = StreamController<FriendLists?>();
    addTearDown(lists.close);
    await pumpHome(tester, lists: lists.stream);
    final onFriends = find.descendant(
      of: find.widgetWithText(NavigationDestination, 'Friends'),
      matching: find.byType(Badge),
    );
    Badge badge() => tester.widget<Badge>(onFriends);
    expect(badge().isLabelVisible, isFalse);

    FriendUser user(String id) =>
        FriendUser(id: id, username: id, displayName: id);
    lists.add(FriendLists(incoming: [user('one'), user('two')]));
    await tester.pumpAndSettle();

    expect(badge().isLabelVisible, isTrue);
    expect(find.text('2'), findsOneWidget);
  });

  group('the Chats tab badge', () {
    ChatSummary chat(int index, {int unreadCount = 5}) => ChatSummary(
      peerId: 'id-$index',
      peerName: 'Peer $index',
      unreadCount: unreadCount,
      lastMessage: ChatMessage(
        id: 'm$index',
        conversationId: 'c$index',
        senderId: 'id-$index',
        body: 'hello',
        status: MessageStatus.sent,
        createdAt: DateTime(2026, 5, 4),
      ),
    );
    final destination = find.widgetWithText(NavigationDestination, 'Chats');
    final onChats = find.descendant(
      of: destination,
      matching: find.byType(Badge),
    );

    late StreamController<List<ChatSummary>?> cache;

    Future<void> pump(WidgetTester tester) async {
      cache = StreamController<List<ChatSummary>?>.broadcast();
      addTearDown(cache.close);
      final messages = MockMessagesRepository();
      when(messages.watchChats).thenAnswer((_) => cache.stream);
      await pumpHome(tester, messagesRepository: messages);
      await tester.pump();
    }

    Future<void> add(WidgetTester tester, List<ChatSummary> chats) async {
      cache.add(chats);
      await tester.pumpAndSettle();
    }

    Finder count(String text) =>
        find.descendant(of: onChats, matching: find.text(text));

    testWidgets('counts unread chats and follows them on both tabs', (
      tester,
    ) async {
      await pump(tester);
      expect(tester.widget<Badge>(onChats).isLabelVisible, isFalse);

      await add(tester, [chat(1), chat(2), chat(3, unreadCount: 0)]);
      expect(count('2'), findsOneWidget);

      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();
      expect(count('2'), findsOneWidget);

      await add(tester, [chat(1), chat(2), chat(3)]);
      expect(count('3'), findsOneWidget);

      await add(tester, [chat(1, unreadCount: 0)]);
      expect(tester.widget<Badge>(onChats).isLabelVisible, isFalse);
    });

    testWidgets('caps at 99+', (tester) async {
      await pump(tester);

      await add(tester, [for (var i = 0; i < 100; i++) chat(i)]);

      expect(count('99+'), findsOneWidget);
    });

    testWidgets('is read with the tab', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      String label() => tester
          .getSemantics(
            find.descendant(of: destination, matching: find.text('Chats')),
          )
          .label;
      expect(label(), isNot(contains('unread')));

      await add(tester, [chat(1)]);
      expect(label(), startsWith('1 chat with unread messages\nChats'));

      await add(tester, [chat(1), chat(2), chat(3)]);
      expect(label(), startsWith('3 chats with unread messages\nChats'));
      handle.dispose();
    });
  });

  testWidgets('shows the banner while offline on both tabs', (tester) async {
    final network = StreamController<bool>();
    addTearDown(network.close);
    await pumpHome(tester, hasNetwork: network.stream);
    expect(find.text('No connection'), findsNothing);

    network.add(false);
    await tester.pump();
    await tester.pump();
    expect(find.text('No connection'), findsOneWidget);

    await tester.tap(find.text('Friends'));
    await tester.pump();
    expect(find.text('No connection'), findsOneWidget);

    // Ends the retry timer.
    await tester.pumpWidget(const SizedBox());
  });
}
