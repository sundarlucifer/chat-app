import 'dart:async';

import 'package:chat_app/app.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/auth/ui/widgets/code_input.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:chat_app/push/ui/in_app_notification_card.dart';
import 'package:chat_app/push/ui/notification_permission_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/incoming_pushes.dart';
import 'helpers/mock_auth_repository.dart';
import 'helpers/mock_friends_repository.dart';
import 'helpers/mock_messages_repository.dart';
import 'helpers/mock_notification_repository.dart';
import 'helpers/mock_push_repository.dart';

void main() {
  final config = AppConfig.fromValues(
    supabaseUrl: 'http://10.0.2.2:54321',
    supabaseAnonKey: 'key',
  );
  late AppDatabase database;
  late ConnectivityRepository connectivity;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
  });

  tearDown(() async {
    await connectivity.dispose();
    await database.close();
  });

  late MockAuthRepository auth;
  final friends = MockFriendsRepository();
  final messages = MockMessagesRepository();
  late StreamController<void> expired;
  String? email;

  setUp(() {
    email = null;
    expired = StreamController<void>.broadcast();
    auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenAnswer((_) => email);
    when(() => auth.sessionExpired).thenAnswer((_) => expired.stream);
    when(auth.hasProfile).thenAnswer((_) async => true);
  });

  tearDown(() => expired.close());

  Widget app({
    NotificationRepository? notifications,
    MessagesRepository? messagesRepository,
    FriendsRepository? friendsRepository,
    PushRepository? push,
  }) => ChatApp(
    config: config,
    database: database,
    connectivity: connectivity,
    auth: auth,
    friends: friendsRepository ?? friends,
    messages: messagesRepository ?? messages,
    push: push ?? MockPushRepository(),
    notifications: notifications ?? MockNotificationRepository(),
  );

  testWidgets('provides the app-wide objects to the tree', (tester) async {
    await tester.pumpWidget(app());

    final context = tester.element(find.byType(Scaffold).first);
    expect(context.read<AppConfig>(), same(config));
    expect(context.read<AppDatabase>(), same(database));
    expect(context.read<FriendsRepository>(), same(friends));
    expect(context.read<MessagesRepository>(), same(messages));
    expect(context.read<AuthRepository>(), same(auth));
    expect(context.read<ConnectivityRepository>(), same(connectivity));
    expect(context.read<ConnectivityCubit>().state, ConnectivityStatus.online);
  });

  testWidgets('renders dark when the system is set to light', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(app());

    final theme = Theme.of(tester.element(find.byType(Scaffold).first));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xff12131c));
  });

  testWidgets('starts on the splash, then opens Login', (tester) async {
    await tester.pumpWidget(app());
    expect(find.text('Dusk Chat'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('a session of a finished account opens Chats', (tester) async {
    email = 'maya@example.com';

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('a session without a profile opens Account details', (
    tester,
  ) async {
    email = 'maya@example.com';
    when(auth.hasProfile).thenAnswer((_) async => false);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Almost there'), findsOneWidget);
  });

  testWidgets('a rejected refresh routes to Login', (tester) async {
    email = 'maya@example.com';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    email = null;
    expired.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('marks nothing under the Unfriend dialog', (tester) async {
    email = 'maya@example.com';
    ChatMessage fromSam(int seq) => ChatMessage(
      id: 'm$seq',
      conversationId: 'c',
      senderId: 'sam',
      body: 'message $seq',
      status: MessageStatus.sent,
      createdAt: DateTime(2026, 5, 15, 12, seq),
      seq: seq,
    );
    final updates = StreamController<List<ChatMessage>>();
    addTearDown(updates.close);
    final friends = MockFriendsRepository();
    when(friends.watchLists).thenAnswer(
      (_) => Stream.value(
        const FriendLists(
          friends: [
            FriendUser(id: 'sam', username: 'sam_r', displayName: 'Sam Rivera'),
          ],
        ),
      ),
    );
    final messages = MockMessagesRepository();
    when(messages.watchChats).thenAnswer(
      (_) => Stream.value([
        ChatSummary(
          peerId: 'sam',
          peerName: 'Sam Rivera',
          unreadCount: 1,
          lastMessage: fromSam(1),
        ),
      ]),
    );
    when(() => messages.watchMessages('sam')).thenAnswer((_) => updates.stream);

    await tester.pumpWidget(
      ChatApp(
        config: config,
        database: database,
        connectivity: connectivity,
        auth: auth,
        friends: friends,
        messages: messages,
        push: MockPushRepository(),
        notifications: MockNotificationRepository(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sam Rivera'));
    await tester.pump();
    updates.add([fromSam(1)]);
    await tester.pumpAndSettle();
    verify(() => messages.markRead('sam', 1)).called(1);

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unfriend'));
    await tester.pumpAndSettle();
    updates.add([fromSam(1), fromSam(2)]);
    await tester.pumpAndSettle();
    verifyNever(() => messages.markRead(any(), any()));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verify(() => messages.markRead('sam', 2)).called(1);
  });

  group('a notification tap', () {
    const message = MessageTap(
      recipientId: 'me',
      senderId: 'sam',
      senderName: 'Sam Rivera',
    );
    const friend = FriendTap(recipientId: 'me');

    late StreamController<NotificationTap> taps;
    late MockNotificationRepository notifications;
    late MockMessagesRepository chats;
    late MockFriendsRepository people;
    late StreamController<IncomingPush> pushes;
    late MockPushRepository push;

    setUp(() {
      pushes = StreamController();
      push = MockPushRepository();
      when(push.watchForegroundPushes).thenAnswer((_) => pushes.stream);
      email = 'maya@example.com';
      when(() => auth.signedInUserId).thenReturn('me');
      when(auth.watchProfile).thenAnswer(
        (_) => Stream.value(
          const Profile(username: 'maya_p', displayName: 'Maya Patel'),
        ),
      );
      when(auth.refreshProfile).thenAnswer((_) async {});
      taps = StreamController();
      notifications = MockNotificationRepository();
      when(notifications.watchTaps).thenAnswer((_) => taps.stream);
      people = MockFriendsRepository();
      when(people.watchLists)
          .thenAnswer((_) => Stream.value(const FriendLists()));
      when(people.refresh).thenAnswer((_) async {});
      chats = MockMessagesRepository();
      when(() => chats.watchMessages('sam'))
          .thenAnswer((_) => Stream.value(const []));
    });

    tearDown(() {
      unawaited(pushes.close());
      return taps.close();
    });

    Future<void> start(WidgetTester tester) async {
      await tester.pumpWidget(
        app(
          notifications: notifications,
          messagesRepository: chats,
          friendsRepository: people,
          push: push,
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder title(String text) => find.widgetWithText(AppBar, text);

    testWidgets('opens the chat of a message', (tester) async {
      await start(tester);

      taps.add(message);
      await tester.pumpAndSettle();

      expect(title('Sam Rivera'), findsOneWidget);
    });

    testWidgets('that started the app waits for the splash', (tester) async {
      taps.add(message);

      await start(tester);

      expect(title('Sam Rivera'), findsOneWidget);
    });

    testWidgets('leaves Chats under the chat, whatever was open', (
      tester,
    ) async {
      await start(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      taps.add(message);
      await tester.pumpAndSettle();
      expect(title('Sam Rivera'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(title('Chats'), findsOneWidget);
    });

    testWidgets('for the chat already open adds no second one', (tester) async {
      await start(tester);
      taps.add(message);
      await tester.pumpAndSettle();

      taps.add(message);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(title('Chats'), findsOneWidget);
    });

    testWidgets('on a friend push opens the Friends tab', (tester) async {
      await start(tester);
      taps.add(message);
      await tester.pumpAndSettle();

      taps.add(friend);
      await tester.pumpAndSettle();

      expect(title('Friends'), findsOneWidget);
    });

    testWidgets('that started the app can open the Friends tab', (
      tester,
    ) async {
      taps.add(friend);

      await start(tester);

      expect(title('Friends'), findsOneWidget);
    });

    testWidgets('without a session lands on Login and is dropped', (
      tester,
    ) async {
      email = null;
      taps.add(message);

      await start(tester);

      expect(find.text('Welcome back'), findsOneWidget);
      expect(title('Sam Rivera'), findsNothing);
    });

    testWidgets('after the session ended goes to Login', (tester) async {
      await start(tester);
      email = null;

      taps.add(friend);
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('for another account is dropped', (tester) async {
      await start(tester);

      taps.add(const FriendTap(recipientId: 'someone else'));
      await tester.pumpAndSettle();

      expect(title('Chats'), findsOneWidget);
    });

    testWidgets('during an unfinished signup is dropped', (tester) async {
      when(auth.hasProfile).thenAnswer((_) async => false);
      await start(tester);

      taps.add(message);
      await tester.pumpAndSettle();

      expect(find.text('Almost there'), findsOneWidget);
    });

    testWidgets('for another chat leaves only Chats under it', (tester) async {
      when(() => chats.watchMessages('ana'))
          .thenAnswer((_) => Stream.value(const []));
      await start(tester);
      taps.add(message);
      await tester.pumpAndSettle();

      taps.add(
        const MessageTap(
          recipientId: 'me',
          senderId: 'ana',
          senderName: 'Ana Diaz',
        ),
      );
      await tester.pumpAndSettle();
      expect(title('Ana Diaz'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(title('Chats'), findsOneWidget);
    });

    group('with a dialog or menu open', () {
      const ana = FriendUser(
        id: 'ana',
        username: 'ana_d',
        displayName: 'Ana Diaz',
      );

      setUp(() {
        when(people.watchLists)
            .thenAnswer((_) => Stream.value(const FriendLists(friends: [ana])));
        when(() => chats.watchMessages('ana'))
            .thenAnswer((_) => Stream.value(const []));
      });

      Future<void> openUnfriend(WidgetTester tester) async {
        await start(tester);
        taps.add(
          const MessageTap(
            recipientId: 'me',
            senderId: 'ana',
            senderName: 'Ana Diaz',
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Unfriend'));
        await tester.pumpAndSettle();
        expect(find.text('Unfriend Ana Diaz?'), findsOneWidget);
      }

      testWidgets('a message tap opens its chat without it', (tester) async {
        await openUnfriend(tester);

        taps.add(message);
        await tester.pumpAndSettle();

        expect(find.text('Unfriend Ana Diaz?'), findsNothing);
        expect(title('Sam Rivera'), findsOneWidget);
      });

      testWidgets('a tap for the chat under it uncovers the chat', (
        tester,
      ) async {
        await openUnfriend(tester);

        taps.add(
          const MessageTap(
            recipientId: 'me',
            senderId: 'ana',
            senderName: 'Ana Diaz',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unfriend Ana Diaz?'), findsNothing);
        expect(title('Ana Diaz'), findsOneWidget);
      });

      testWidgets('a friend tap opens the Friends tab without it', (
        tester,
      ) async {
        await openUnfriend(tester);

        taps.add(friend);
        await tester.pumpAndSettle();

        expect(find.text('Unfriend Ana Diaz?'), findsNothing);
        expect(title('Friends'), findsOneWidget);
      });

      testWidgets('a tap closes it while the request runs', (tester) async {
        final request = Completer<void>();
        when(() => people.unfriend(ana)).thenAnswer((_) => request.future);
        await openUnfriend(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Unfriend'));
        await tester.pump();

        taps.add(message);
        await tester.pumpAndSettle();
        request.completeError(const NetworkException());
        await tester.pumpAndSettle();

        verify(() => people.unfriend(ana)).called(1);
        expect(find.text('Unfriend Ana Diaz?'), findsNothing);
        expect(title('Sam Rivera'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('a menu is closed by a tap for its chat', (tester) async {
        await start(tester);
        const tap = MessageTap(
          recipientId: 'me',
          senderId: 'ana',
          senderName: 'Ana Diaz',
        );
        taps.add(tap);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More options'));
        await tester.pumpAndSettle();

        taps.add(tap);
        await tester.pumpAndSettle();

        expect(find.text('Unfriend'), findsNothing);
        expect(title('Ana Diaz'), findsOneWidget);
      });

      testWidgets('a dropped tap leaves it open', (tester) async {
        await openUnfriend(tester);

        taps.add(const FriendTap(recipientId: 'someone else'));
        await tester.pumpAndSettle();

        expect(find.text('Unfriend Ana Diaz?'), findsOneWidget);
      });
    });

    group('an in-app notification', () {
      final card = find.byType(InAppNotificationCard);

      // Not `pumpAndSettle`, which would also pass over the 4 seconds.
      Future<void> receive(WidgetTester tester, IncomingPush pushed) async {
        pushes.add(pushed);
        // The event, the first frame of the slide, then its end.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      IncomingPush friendRequest() =>
          IncomingPush.tryParse(pushData(type: 'friend_request'))!;

      testWidgets('shows over Settings, and opens its chat', (tester) async {
        await start(tester);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();

        await receive(tester, messagePush());
        await tester.tap(card);
        await tester.pumpAndSettle();

        expect(title('Sam Rivera'), findsOneWidget);
        expect(card, findsNothing);
      });

      testWidgets('of a message is not shown on Chats', (tester) async {
        await start(tester);

        await receive(tester, messagePush());
        expect(card, findsNothing);

        await receive(tester, friendRequest());
        expect(card, findsOneWidget);
      });

      testWidgets('of a friend request opens the Friends tab, and is not '
          'shown there', (tester) async {
        await start(tester);
        await receive(tester, friendRequest());

        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(title('Friends'), findsOneWidget);

        await receive(tester, friendRequest());
        expect(card, findsNothing);
        await receive(tester, messagePush());
        expect(card, findsOneWidget);
      });

      testWidgets('is not shown for the chat on screen', (tester) async {
        await start(tester);
        taps.add(message);
        await tester.pumpAndSettle();

        await receive(tester, messagePush());

        expect(card, findsNothing);
      });

      testWidgets('is not shown for another account', (tester) async {
        when(() => auth.signedInUserId).thenReturn('someone else');
        await start(tester);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();

        await receive(tester, messagePush());

        expect(card, findsNothing);
      });

      testWidgets('is not shown on the permission explanation', (tester) async {
        when(notifications.shouldExplain).thenAnswer((_) async => true);
        await start(tester);
        expect(find.byType(NotificationPermissionScreen), findsOneWidget);

        await receive(tester, messagePush());
        expect(card, findsNothing);
        await receive(tester, friendRequest());
        expect(card, findsNothing);
      });

      testWidgets('shows over Add friend', (tester) async {
        await start(tester);
        await tester.tap(find.text('Friends'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add friend'));
        await tester.pumpAndSettle();
        expect(title('Add friend'), findsOneWidget);

        await receive(tester, friendRequest());

        expect(card, findsOneWidget);
      });

      testWidgets('is not shown before home', (tester) async {
        email = null;
        await start(tester);

        await receive(tester, messagePush());

        expect(card, findsNothing);
      });

      testWidgets('hides on reaching the chat it is for', (tester) async {
        await start(tester);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await receive(tester, messagePush());
        expect(card, findsOneWidget);

        taps.add(message);
        await tester.pumpAndSettle();

        expect(card, findsNothing);
      });

      testWidgets('hides when the session ends', (tester) async {
        await start(tester);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await receive(tester, messagePush());

        email = null;
        expired.add(null);
        await tester.pumpAndSettle();

        expect(find.text('Welcome back'), findsOneWidget);
        expect(card, findsNothing);
      });

      testWidgets('floats over a dialog, and a tap closes it', (tester) async {
        when(people.watchLists).thenAnswer(
          (_) => Stream.value(
            const FriendLists(
              friends: [
                FriendUser(
                  id: 'ana',
                  username: 'ana_d',
                  displayName: 'Ana Diaz',
                ),
              ],
            ),
          ),
        );
        when(() => chats.watchMessages('ana'))
            .thenAnswer((_) => Stream.value(const []));
        await start(tester);
        taps.add(
          const MessageTap(
            recipientId: 'me',
            senderId: 'ana',
            senderName: 'Ana Diaz',
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('More options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Unfriend'));
        await tester.pumpAndSettle();

        await receive(tester, messagePush());
        await tester.tap(card);
        await tester.pumpAndSettle();

        expect(find.text('Unfriend Ana Diaz?'), findsNothing);
        expect(title('Sam Rivera'), findsOneWidget);
      });
    });

    group('while a screen waits for its own request', () {
      setUp(() {
        when(chats.unsentCount).thenAnswer((_) async => 0);
      });

      // Not `pumpAndSettle`: a button in progress never stops animating.
      Future<void> wait(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
      }

      Future<void> tapDuringRequest(WidgetTester tester) async {
        taps.add(message);
        await wait(tester);
      }

      Future<void> press(WidgetTester tester, String label) async {
        await tester.tap(find.text(label));
        await wait(tester);
      }

      Future<void> openSettings(WidgetTester tester) async {
        await start(tester);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
      }

      testWidgets('a log out still ends on Login', (tester) async {
        final request = Completer<void>();
        when(auth.logOut).thenAnswer((_) async {
          await request.future;
          email = null;
        });
        await openSettings(tester);
        await press(tester, 'Log out');

        await tapDuringRequest(tester);
        request.complete();
        await tester.pumpAndSettle();

        expect(find.text('Welcome back'), findsOneWidget);
      });

      testWidgets('a log out that fails signed out is still finished', (
        tester,
      ) async {
        final request = Completer<void>();
        when(auth.logOut).thenAnswer((_) async {
          await request.future;
          email = null;
          throw const NetworkException();
        });
        await openSettings(tester);
        await press(tester, 'Log out');

        await tapDuringRequest(tester);
        request.complete();
        await tester.pumpAndSettle();

        expect(find.text('Log out anyway'), findsOneWidget);
      });

      testWidgets('a log out still counting what is unsent goes on', (
        tester,
      ) async {
        final count = Completer<int>();
        when(chats.unsentCount).thenAnswer((_) => count.future);
        when(auth.logOut).thenAnswer((_) async => email = null);
        await openSettings(tester);
        await press(tester, 'Log out');

        await tapDuringRequest(tester);
        count.complete(0);
        await tester.pumpAndSettle();

        expect(find.text('Welcome back'), findsOneWidget);
      });

      testWidgets('"Log out anyway" still ends on Login', (tester) async {
        final request = Completer<void>();
        when(auth.logOut).thenThrow(const NetworkException());
        when(auth.logOutAnyway).thenAnswer((_) async {
          await request.future;
          email = null;
        });
        await openSettings(tester);
        await press(tester, 'Log out');
        await press(tester, 'Log out anyway');

        await tapDuringRequest(tester);
        request.complete();
        await tester.pumpAndSettle();

        expect(find.text('Welcome back'), findsOneWidget);
      });

      testWidgets('a log in still opens Chats', (tester) async {
        final request = Completer<void>();
        email = null;
        when(() => auth.logIn(any(), any())).thenAnswer((_) async {
          await request.future;
          email = 'maya@example.com';
          return true;
        });
        await start(tester);
        // Login pushed over signup, which going to Login would replace.
        await press(tester, 'Create account');
        await press(tester, 'Log in');
        await tester.enterText(
          find.widgetWithText(TextField, 'Email'),
          'maya@example.com',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Password'),
          'password1',
        );
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
        await wait(tester);

        await tapDuringRequest(tester);
        request.complete();
        await tester.pumpAndSettle();

        expect(title('Chats'), findsOneWidget);
      });

      testWidgets('a password reset still opens Chats', (tester) async {
        final request = Completer<void>();
        email = null;
        when(() => auth.requestResetCode(any())).thenAnswer((_) async {});
        when(() => auth.verifyResetCode(any(), any())).thenAnswer((_) async {
          await request.future;
          email = 'maya@example.com';
          return true;
        });
        when(() => auth.setPassword(any())).thenAnswer((_) async {});
        await start(tester);
        await press(tester, 'Forgot password?');
        await tester.enterText(
          find.widgetWithText(TextField, 'Email'),
          'maya@example.com',
        );
        await tester.pump();
        await press(tester, 'Send code');
        await tester.enterText(
          find.descendant(
            of: find.byType(CodeInput),
            matching: find.byType(TextField),
          ),
          '482913',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'New password'),
          'new-password',
        );
        await tester.pump();
        await press(tester, 'Save password');

        await tapDuringRequest(tester);
        request.complete();
        await tester.pumpAndSettle();

        expect(title('Chats'), findsOneWidget);
      });

      testWidgets('an email verification still opens Chats', (tester) async {
        final request = Completer<void>();
        email = null;
        when(() => auth.isEmailRegistered(any()))
            .thenAnswer((_) async => false);
        when(() => auth.requestCode(any())).thenAnswer((_) async {});
        when(() => auth.verifyCode(any(), any())).thenAnswer((_) async {
          await request.future;
          email = 'maya@example.com';
          return true;
        });
        await start(tester);
        await press(tester, 'Create account');
        await tester.enterText(
          find.widgetWithText(TextField, 'Email'),
          'maya@example.com',
        );
        await tester.pump();
        await press(tester, 'Send code');
        await tester.enterText(find.byType(TextField), '482913');
        await tester.pump();
        await press(tester, 'Verify');

        await tapDuringRequest(tester);
        request.complete();
        await tester.pumpAndSettle();

        expect(title('Chats'), findsOneWidget);
      });
    });

    testWidgets('leaves a failed logout that has to be finished', (
      tester,
    ) async {
      when(chats.unsentCount).thenAnswer((_) async => 0);
      when(auth.logOut).thenAnswer((_) async {
        email = null;
        throw const NetworkException();
      });
      await start(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      taps.add(message);
      await tester.pumpAndSettle();

      expect(find.text('Log out anyway'), findsOneWidget);
    });
  });
}
