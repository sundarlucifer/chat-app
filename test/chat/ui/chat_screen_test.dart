import 'dart:async';

import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/chat_screen.dart';
import 'package:chat_app/chat/ui/widgets/message_bubble.dart';
import 'package:chat_app/chat/ui/widgets/new_messages_pill.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/unfriend_dialog.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:clock/clock.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';
import '../../helpers/mock_notification_repository.dart';

class _MockSyncCubit extends Mock implements SyncCubit;

void main() {
  const sam = FriendUser(
    id: 'sam',
    username: 'sam_r',
    displayName: 'Sam Rivera',
  );
  const friendsWithSam = FriendLists(friends: [sam]);

  // A Friday.
  final now = DateTime(2026, 5, 15, 12);

  var nextId = 0;
  ChatMessage message(
    String body,
    DateTime at, {
    bool mine = false,
    MessageStatus status = MessageStatus.sent,
    int? seq,
  }) => ChatMessage(
    id: 'm${nextId++}',
    seq: seq,
    conversationId: 'c',
    senderId: mine ? 'me' : 'sam',
    body: body,
    status: status,
    createdAt: at,
  );

  Future<void> pumpChat(
    WidgetTester tester, {
    List<ChatMessage>? messages,
    SyncStatus status = SyncStatus.online,
    SyncStatus Function()? statusNow,
    bool use24Hours = true,
    double textScale = 1,
    Stream<List<ChatMessage>>? stream,
    MockMessagesRepository? mock,
    Stream<SyncStatus>? syncChanges,
    Stream<FriendLists?>? lists,
    MockFriendsRepository? friendsMock,
    MockNotificationRepository? notificationsMock,
  }) async {
    final repository = mock ?? MockMessagesRepository();
    when(() => repository.watchMessages('sam')).thenAnswer(
      (_) =>
          stream ??
          (messages == null ? const Stream.empty() : Stream.value(messages)),
    );
    final friends = friendsMock ?? MockFriendsRepository();
    when(friends.watchLists)
        .thenAnswer((_) => lists ?? Stream.value(friendsWithSam));
    final connectivity = ConnectivityCubit(
      ConnectivityRepository(hasNetwork: const Stream.empty()),
    );
    addTearDown(connectivity.close);
    final sync = _MockSyncCubit();
    when(() => sync.state).thenAnswer((_) => statusNow?.call() ?? status);
    when(() => sync.stream)
        .thenAnswer((_) => syncChanges ?? const Stream.empty());
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          key: UniqueKey(),
          providers: [
            RepositoryProvider<MessagesRepository>.value(value: repository),
            RepositoryProvider<FriendsRepository>.value(value: friends),
            RepositoryProvider<NotificationRepository>.value(
              value: notificationsMock ?? MockNotificationRepository(),
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<SyncCubit>.value(value: sync),
              BlocProvider<ConnectivityCubit>.value(value: connectivity),
            ],
            child: MaterialApp(
              theme: AppTheme.dark(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  alwaysUse24HourFormat: use24Hours,
                  textScaler: TextScaler.linear(textScale),
                ),
                child: child!,
              ),
              home: const ChatScreen(
                peerId: 'sam',
                onUnfriend: showUnfriendDialog,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    });
  }

  Finder body(String text) => find.textContaining(text);
  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  testWidgets('shows the friend name in the app bar', (tester) async {
    await pumpChat(tester, messages: const []);

    expect(find.widgetWithText(AppBar, 'Sam Rivera'), findsOneWidget);
  });

  testWidgets('shows the friend @username under the name', (tester) async {
    await pumpChat(tester, messages: const []);
    await tester.pump();

    final username = find.text('@sam_r');
    expect(
      find.descendant(of: find.byType(AppBar), matching: username),
      findsOneWidget,
    );
    final name = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Sam Rivera'),
    );
    expect(
      tester.getTopLeft(username).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(name).dy),
    );
    final theme = Theme.of(tester.element(username));
    expect(
      tester.widget<Text>(find.text('@sam_r')).style!.color,
      theme.colorScheme.onSurfaceVariant,
    );
  });

  testWidgets('shows the cached @username of a former friend', (tester) async {
    final repository = MockMessagesRepository();
    when(
      () => repository.watchPeer('sam'),
    ).thenAnswer((_) => Stream.value((name: 'Sam Rivera', username: 'sam_r')));
    await pumpChat(
      tester,
      mock: repository,
      messages: const [],
      lists: Stream.value(const FriendLists()),
    );
    await tester.pump();

    expect(find.widgetWithText(AppBar, '@sam_r'), findsOneWidget);
  });

  testWidgets('shows only the name while no username is cached', (
    tester,
  ) async {
    final repository = MockMessagesRepository();
    when(() => repository.watchPeer('sam'))
        .thenAnswer((_) => Stream.value((name: 'Sam Rivera', username: null)));
    await pumpChat(
      tester,
      mock: repository,
      messages: const [],
      lists: Stream.value(const FriendLists()),
    );
    await tester.pump();

    expect(find.widgetWithText(AppBar, 'Sam Rivera'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
  });

  testWidgets('shows a spinner until the cache has been read', (tester) async {
    await pumpChat(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Say hi'), findsNothing);
  });

  testWidgets('invites to say hi in an empty chat', (tester) async {
    await pumpChat(tester, messages: const []);

    expect(find.text('Say hi'), findsOneWidget);
    expect(
      find.text('This is the start of your chat with Sam.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('keeps the spinner until an empty chat has been fetched', (
    tester,
  ) async {
    final history = StreamController<ChatHistory>();
    final repository = MockMessagesRepository();
    when(() => repository.watchHistory('sam'))
        .thenAnswer((_) => history.stream);
    await pumpChat(tester, messages: const [], mock: repository);
    history.add(const ChatHistory(fetched: false, hasOlder: false));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Say hi'), findsNothing);

    history.add(const ChatHistory(fetched: true, hasOlder: false));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Say hi'), findsOneWidget);
  });

  group('older messages', () {
    const failure = 'Couldn’t load older messages';

    List<ChatMessage> page(int from, int count) => [
      for (var i = from; i < from + count; i++)
        message('message $i', now.add(Duration(seconds: i))),
    ];

    late MockMessagesRepository repository;
    late StreamController<List<ChatMessage>> chat;
    late Completer<void> answer;

    setUp(() {
      repository = MockMessagesRepository();
      chat = StreamController();
      when(() => repository.watchHistory('sam')).thenAnswer(
        (_) => Stream.value(const ChatHistory(fetched: true, hasOlder: true)),
      );
      when(() => repository.loadOlder('sam')).thenAnswer((_) => answer.future);
    });

    /// Also makes [answer], which has to be in the test's own zone to
    /// complete during a pump.
    Future<void> open(
      WidgetTester tester,
      List<ChatMessage> cached, {
      double textScale = 1,
    }) async {
      answer = Completer();
      await pumpChat(
        tester,
        stream: chat.stream,
        mock: repository,
        textScale: textScale,
      );
      chat.add(cached);
      await tester.pump();
      await tester.pump();
    }

    Future<void> scrollToTop(WidgetTester tester) async {
      final position = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      // The extent is an estimate until the far end has been laid out.
      for (var i = 0; i < 5; i++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
      }
    }

    testWidgets('are fetched only on reaching the top', (tester) async {
      await open(tester, page(50, 50));

      verifyNever(() => repository.loadOlder(any()));
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await scrollToTop(tester);

      verify(() => repository.loadOlder('sam')).called(1);
      final spinner = find.byType(CircularProgressIndicator);
      expect(tester.getSize(spinner), const Size.square(22));
      expect(
        tester.getBottomLeft(spinner).dy,
        lessThan(top(tester, body('message 50'))),
      );
    });

    testWidgets('are fetched at once for a chat shorter than the screen', (
      tester,
    ) async {
      await open(tester, page(50, 2));

      verify(() => repository.loadOlder('sam')).called(1);
    });

    testWidgets('are not fetched at the start of a chat', (tester) async {
      when(() => repository.watchHistory('sam')).thenAnswer(
        (_) => Stream.value(const ChatHistory(fetched: true, hasOlder: false)),
      );

      await open(tester, page(1, 2));

      verifyNever(() => repository.loadOlder(any()));
    });

    testWidgets('arrive without moving the ones on screen', (tester) async {
      await open(tester, page(50, 50));
      await scrollToTop(tester);
      final before = top(tester, body('message 55'));

      // The fetch ends before the cache is read again.
      answer.complete();
      await tester.pump();
      await tester.pump();
      expect(top(tester, body('message 55')), before);

      chat.add(page(0, 100));
      await tester.pump();
      await tester.pump();

      expect(top(tester, body('message 55')), before);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('that reach the start leave the messages where they are', (
      tester,
    ) async {
      final history = StreamController<ChatHistory>();
      when(() => repository.watchHistory('sam'))
          .thenAnswer((_) => history.stream);
      await open(tester, page(50, 50));
      history.add(const ChatHistory(fetched: true, hasOlder: true));
      await tester.pump();
      await scrollToTop(tester);
      final before = top(tester, body('message 55'));

      history.add(const ChatHistory(fetched: true, hasOlder: false));
      await tester.pump();
      await tester.pump();

      expect(top(tester, body('message 55')), before);
    });

    testWidgets('are fetched again when the next top is reached', (
      tester,
    ) async {
      when(() => repository.loadOlder('sam')).thenAnswer((_) async {});
      await open(tester, page(100, 50));
      await scrollToTop(tester);
      chat.add(page(50, 100));
      await tester.pump();

      await scrollToTop(tester);

      verify(() => repository.loadOlder('sam')).called(2);
    });

    testWidgets('that fail offer a retry', (tester) async {
      await open(tester, page(50, 2));
      answer.completeError(const NetworkException());
      await tester.pump();
      await tester.pump();

      expect(find.text(failure), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      verify(() => repository.loadOlder('sam')).called(1);

      when(() => repository.loadOlder('sam')).thenAnswer((_) async {});
      await tester.tap(find.text('Try again'));
      await tester.pump();
      chat.add(page(48, 4));
      await tester.pump();

      expect(find.text(failure), findsNothing);
      expect(body('message 48'), findsOneWidget);
    });

    testWidgets('style the retry as designed', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester, page(50, 2));
      answer.completeError(const NetworkException());
      await tester.pump();
      await tester.pump();

      final theme = AppTheme.dark();
      final text = tester.widget<Text>(find.text(failure));
      expect(text.style!.fontSize, 12);
      expect(text.style!.color, theme.colorScheme.onSurfaceVariant);
      final retry = tester.widget<Text>(find.text('Try again'));
      expect(retry.style!.color, theme.colorScheme.primary);
      expect(retry.style!.fontWeight, FontWeight.w700);
      final chip = find.ancestor(
        of: find.text(failure),
        matching: find.byType(DecoratedBox),
      );
      expect(tester.getSize(chip.first).height, 34);
      expect(
        tester.getSemantics(find.text(failure)),
        isSemantics(
          label: '$failure\nTry again',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('keep the retry on screen with large text', (tester) async {
      await open(tester, page(50, 1), textScale: 3);
      answer.completeError(const NetworkException());
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  testWidgets('shows cached messages offline, with the banner', (tester) async {
    await pumpChat(
      tester,
      messages: [message('hello', now)],
      status: SyncStatus.offline,
    );

    expect(find.text('No connection'), findsOneWidget);
    expect(body('hello'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('puts the newest at the bottom and own on the right', (
    tester,
  ) async {
    await pumpChat(
      tester,
      messages: [message('older', now), message('newer', now, mine: true)],
    );

    expect(top(tester, body('older')), lessThan(top(tester, body('newer'))));
    final width = tester.getSize(find.byType(Scaffold)).width;
    expect(tester.getCenter(body('older')).dx, lessThan(width / 2));
    expect(tester.getCenter(body('newer')).dx, greaterThan(width / 2));
    expect(
      top(tester, body('newer')),
      greaterThan(tester.getSize(find.byType(Scaffold)).height / 2),
    );
  });

  testWidgets('separates the days', (tester) async {
    await pumpChat(
      tester,
      messages: [
        message('a', DateTime(2025, 12, 31, 10)),
        message('b', DateTime(2026, 5, 8, 10)),
        message('c', DateTime(2026, 5, 9, 10)),
        message('d', DateTime(2026, 5, 14, 23, 59)),
        message('e', DateTime(2026, 5, 15, 0, 1)),
        message('f', DateTime(2026, 5, 15, 11)),
      ],
    );

    for (final label in [
      'Dec 31, 2025',
      'May 8, 2026',
      'Saturday',
      'Yesterday',
      'Today',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  for (final status in [MessageStatus.pending, MessageStatus.failed]) {
    testWidgets('never goes back a day below a ${status.name} message', (
      tester,
    ) async {
      await pumpChat(
        tester,
        messages: [
          message('before', DateTime(2026, 5, 14, 9)),
          message('received', DateTime(2026, 5, 15, 9)),
          message(
            'unsent',
            DateTime(2026, 5, 14, 22),
            mine: true,
            status: status,
          ),
          message(
            'later',
            DateTime(2026, 5, 15, 10),
            mine: true,
            status: MessageStatus.pending,
          ),
        ],
      );

      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(
        top(tester, find.text('Yesterday')),
        lessThan(top(tester, find.text('Today'))),
      );
    });
  }

  TextStyle styleOf(WidgetTester tester, Finder text) => tester
      .widget<RichText>(
        find.descendant(of: text, matching: find.byType(RichText)),
      )
      .text
      .style!;

  testWidgets('styles the app bar as designed', (tester) async {
    await pumpChat(tester, messages: const []);

    final name = styleOf(
      tester,
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Sam Rivera'),
      ),
    );
    expect(name.fontFamily, 'Figtree');
    expect(name.fontSize, 17);
    expect(name.fontWeight, FontWeight.w700);
    final shape = tester.widget<AppBar>(find.byType(AppBar)).shape! as Border;
    expect(shape.bottom.color, const Color(0xff1c1e2b));
    expect(tester.getSize(find.byType(AppBar)).height, 64);
  });

  testWidgets('styles the day labels and bubbles as designed', (tester) async {
    await pumpChat(
      tester,
      messages: [
        message('hello', DateTime(2026, 5, 15, 9), mine: true),
        message(
          'refused',
          DateTime(2026, 5, 15, 10),
          mine: true,
          status: MessageStatus.failed,
        ),
      ],
    );

    expect(styleOf(tester, find.text('Today')).fontWeight, FontWeight.w600);
    Finder bubble(String text) =>
        find.ancestor(of: body(text), matching: find.byType(Container)).first;
    expect(
      top(tester, bubble('hello')) -
          tester.getBottomLeft(find.text('Today')).dy,
      12,
    );
    final text = styleOf(tester, body('hello'));
    expect(text.fontSize! * text.height!, 21);
    final time = styleOf(tester, find.text('09:00'));
    expect(time.fontSize! * time.height!, closeTo(15, 0.001));
    expect(time.color, const Color(0xff7a4a26));
    expect(
      tester.getTopLeft(find.byIcon(Icons.error_outline)).dx -
          tester.getTopRight(bubble('refused')).dx,
      8,
    );
  });

  testWidgets('shows times in 24 hours as HH:mm', (tester) async {
    await pumpChat(
      tester,
      messages: [message('hello', DateTime(2026, 5, 15, 9, 5))],
    );

    expect(find.text('09:05'), findsOneWidget);
  });

  testWidgets('shows times in 12 hours when the device does', (tester) async {
    await pumpChat(
      tester,
      messages: [message('hello', DateTime(2026, 5, 15, 18, 5))],
      use24Hours: false,
    );

    expect(find.text('6:05 PM'), findsOneWidget);
  });

  testWidgets('shows a clock and no time on a pending message', (tester) async {
    await pumpChat(
      tester,
      messages: [
        message('sent', DateTime(2026, 5, 15, 9), mine: true),
        message(
          'waiting',
          DateTime(2026, 5, 15, 10),
          mine: true,
          status: MessageStatus.pending,
        ),
      ],
    );

    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(find.text('10:00'), findsNothing);
    expect(find.text('09:00'), findsOneWidget);
    expect(top(tester, body('sent')), lessThan(top(tester, body('waiting'))));
  });

  testWidgets('marks a failed message', (tester) async {
    await pumpChat(
      tester,
      messages: [
        message(
          'refused',
          DateTime(2026, 5, 15, 10),
          mine: true,
          status: MessageStatus.failed,
        ),
      ],
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('10:00'), findsNothing);
  });

  testWidgets('says who sent a message and its state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpChat(
      tester,
      messages: [
        message('hello', DateTime(2026, 5, 15, 9)),
        message(
          'waiting',
          DateTime(2026, 5, 15, 10),
          mine: true,
          status: MessageStatus.pending,
        ),
      ],
    );

    expect(find.bySemanticsLabel('Sam Rivera\nhello\n09:00'), findsOneWidget);
    expect(find.bySemanticsLabel('You\nwaiting\nSending'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('sends, then shows the message pending and sent', (tester) async {
    final repository = MockMessagesRepository();
    final stream = StreamController<List<ChatMessage>>();
    addTearDown(stream.close);
    when(
      () => repository.send(
        'sam',
        'hi',
        peerName: any(named: 'peerName'),
        peerUsername: any(named: 'peerUsername'),
      ),
    ).thenAnswer((_) async {
      stream.add([
        message(
          'hi',
          DateTime(2026, 5, 15, 10),
          mine: true,
          status: MessageStatus.pending,
        ),
      ]);
    });
    await pumpChat(tester, mock: repository, stream: stream.stream);
    stream.add(const []);
    await tester.pump();

    await tester.enterText(find.byType(TextField), ' hi ');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump();

    verify(
      () => repository.send(
        'sam',
        'hi',
        peerName: any(named: 'peerName'),
        peerUsername: any(named: 'peerUsername'),
      ),
    ).called(1);
    expect(find.byIcon(Icons.schedule), findsOneWidget);

    stream.add([message('hi', DateTime(2026, 5, 15, 10, 1), mine: true)]);
    await tester.pump();
    await tester.pump();

    expect(find.byIcon(Icons.schedule), findsNothing);
    expect(find.text('10:01'), findsOneWidget);
  });

  testWidgets('scrolls to the bottom on send', (tester) async {
    final repository = MockMessagesRepository();
    when(
      () => repository.send(
        'sam',
        'hi',
        peerName: any(named: 'peerName'),
        peerUsername: any(named: 'peerUsername'),
      ),
    ).thenAnswer((_) async {});
    await pumpChat(
      tester,
      mock: repository,
      messages: [for (var i = 0; i < 40; i++) message('message $i', now)],
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    expect(position().pixels, greaterThan(0));

    await tester.enterText(find.byType(TextField), 'hi');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();

    expect(position().pixels, 0);
  });

  testWidgets('keeps the draft when the connection changes', (tester) async {
    // Broadcast, as a cubit's stream is.
    final sync = StreamController<SyncStatus>.broadcast();
    addTearDown(sync.close);
    await pumpChat(tester, messages: const [], syncChanges: sync.stream);
    await tester.enterText(find.byType(TextField), 'draft');

    sync.add(SyncStatus.offline);
    await tester.pump();

    expect(find.text('draft'), findsOneWidget);
  });

  testWidgets('does not overflow with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 480)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final long = 'a long message ' * 20;
    await pumpChat(
      tester,
      messages: [
        message('x' * 200, DateTime(2026, 5, 14, 9)),
        message(long, DateTime(2026, 5, 15, 9), mine: true),
        message(
          long,
          DateTime(2026, 5, 15, 10),
          mine: true,
          status: MessageStatus.failed,
        ),
      ],
      textScale: 3,
    );
    expect(tester.takeException(), isNull);

    await pumpChat(tester, messages: const [], textScale: 3);
    expect(tester.takeException(), isNull);

    // With the keyboard up and a long draft.
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.enterText(find.byType(TextField), 'a\n' * 2000);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  group('new messages', () {
    late StreamController<List<ChatMessage>> chat;
    late List<ChatMessage> shown;

    final pill = find.textContaining(RegExp(r'new messages?$'));
    ScrollPosition position(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;

    Future<void> open(
      WidgetTester tester, {
      MockMessagesRepository? mock,
    }) async {
      chat = StreamController();
      addTearDown(chat.close);
      shown = [for (var i = 0; i < 40; i++) message('message $i', now)];
      await pumpChat(tester, mock: mock, stream: chat.stream);
      chat.add(shown);
      await tester.pumpAndSettle();
    }

    Future<void> receive(
      WidgetTester tester,
      String text, {
      bool mine = false,
    }) async {
      shown = [...shown, message(text, now, mine: mine)];
      chat.add(shown);
      await tester.pumpAndSettle();
    }

    Future<void> scrollUp(WidgetTester tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
      await tester.pumpAndSettle();
    }

    testWidgets('follows incoming messages at the bottom', (tester) async {
      await open(tester);

      await receive(tester, 'first');
      await receive(tester, 'second\n' * 8);

      expect(position(tester).pixels, 0);
      expect(body('second').hitTestable(), findsOneWidget);
      expect(pill, findsNothing);
    });

    testWidgets('counts them without moving the list when scrolled up', (
      tester,
    ) async {
      await open(tester);
      await scrollUp(tester);
      final before = top(tester, body('message 20'));
      expect(pill, findsNothing);

      await receive(tester, 'first');
      expect(find.text('1 new message'), findsOneWidget);
      await receive(tester, 'second');

      expect(find.text('2 new messages'), findsOneWidget);
      expect(top(tester, body('message 20')), before);
      expect(body('second').hitTestable(), findsNothing);
    });

    testWidgets('goes to the bottom from the pill', (tester) async {
      await open(tester);
      await scrollUp(tester);
      await receive(tester, 'first');

      await tester.tap(pill);
      await tester.pumpAndSettle();

      expect(position(tester).pixels, 0);
      expect(body('first').hitTestable(), findsOneWidget);
      expect(pill, findsNothing);
    });

    testWidgets('drops the pill on scrolling back down', (tester) async {
      await open(tester);
      await scrollUp(tester);
      await receive(tester, 'first');

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();

      expect(pill, findsNothing);
      expect(position(tester).pixels, 0);
      expect(body('first').hitTestable(), findsOneWidget);
      await receive(tester, 'second');
      expect(body('second').hitTestable(), findsOneWidget);
    });

    testWidgets('counts only what the friend sent', (tester) async {
      await open(tester);
      await scrollUp(tester);

      // Sent from another device.
      await receive(tester, 'elsewhere', mine: true);

      expect(pill, findsNothing);
    });

    testWidgets('does not count an older page', (tester) async {
      await open(tester);
      await scrollUp(tester);

      shown = [message('older', now), ...shown];
      chat.add(shown);
      await tester.pumpAndSettle();

      expect(pill, findsNothing);
    });

    testWidgets('shows a sent message after being scrolled up', (tester) async {
      final repository = MockMessagesRepository();
      when(
        () => repository.send(
          'sam',
          'hi',
          peerName: any(named: 'peerName'),
          peerUsername: any(named: 'peerUsername'),
        ),
      ).thenAnswer((_) async {});
      await open(tester, mock: repository);
      await scrollUp(tester);
      await receive(tester, 'first');

      await tester.enterText(find.byType(TextField), 'hi');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await receive(tester, 'hi', mine: true);

      expect(position(tester).pixels, 0);
      expect(body('hi').hitTestable(), findsOneWidget);
      expect(pill, findsNothing);
    });

    group('with an unsent message', () {
      final incoming = find.textContaining('incoming ');

      Future<void> openUnsent(WidgetTester tester) async {
        await open(tester);
        shown = [
          ...shown,
          message('unsent', now, mine: true, status: MessageStatus.failed),
        ];
        chat.add(shown);
        await tester.pumpAndSettle();
      }

      /// As the cubit does, keeps the unsent message last.
      Future<void> receiveBefore(WidgetTester tester, String text) async {
        shown = [
          ...shown.take(shown.length - 1),
          message(text, now),
          shown.last,
        ];
        chat.add(shown);
        await tester.pumpAndSettle();
      }

      Finder numbered(int i) =>
          find.textContaining(RegExp('^message $i(?!\\d)'));

      /// The tops of the messages on screen.
      Map<int, double> onScreen(WidgetTester tester) => {
        for (var i = 0; i < 40; i++)
          if (numbered(i).hitTestable().evaluate().isNotEmpty)
            i: top(tester, numbered(i)),
      };

      for (final (name, distance) in [('a little', 30.0), ('far', 1500.0)]) {
        testWidgets('does not move the list, scrolled up $name', (
          tester,
        ) async {
          await openUnsent(tester);
          position(tester).jumpTo(distance);
          await tester.pumpAndSettle();
          final before = onScreen(tester);
          expect(before, isNotEmpty);

          for (var i = 0; i < 6; i++) {
            await receiveBefore(tester, 'incoming $i');
          }

          for (final MapEntry(key: i, value: y) in before.entries) {
            expect(top(tester, numbered(i)), y, reason: 'message $i');
          }
          expect(find.text('6 new messages'), findsOneWidget);
        });
      }

      testWidgets('keeps it below the new ones', (tester) async {
        await openUnsent(tester);
        await scrollUp(tester);
        for (var i = 0; i < 6; i++) {
          await receiveBefore(tester, 'incoming $i');
        }

        // The extent is an estimate until the far end has been laid out.
        for (var i = 0; i < 2; i++) {
          position(tester).jumpTo(position(tester).minScrollExtent + 20);
          await tester.pumpAndSettle();
        }

        expect(pill, findsOneWidget);
        expect(
          top(tester, body('unsent')),
          greaterThan(top(tester, incoming.last)),
        );
      });

      testWidgets('keeps it at the bottom from the pill', (tester) async {
        await openUnsent(tester);
        await scrollUp(tester);
        await receiveBefore(tester, 'incoming 0');

        await tester.tap(pill);
        await tester.pumpAndSettle();

        expect(position(tester).pixels, 0);
        expect(
          top(tester, body('unsent')),
          greaterThan(top(tester, body('incoming 0'))),
        );
        expect(pill, findsNothing);
      });
    });

    testWidgets('counts them in a chat that holds only unsent messages', (
      tester,
    ) async {
      chat = StreamController();
      addTearDown(chat.close);
      shown = [
        for (var i = 0; i < 40; i++)
          message('unsent $i', now, mine: true, status: MessageStatus.pending),
      ];
      await pumpChat(tester, stream: chat.stream);
      chat.add(shown);
      await tester.pumpAndSettle();
      await scrollUp(tester);
      final before = top(tester, body('unsent 30'));

      // Unsent messages stay last, so it arrives before all of them.
      shown = [message('first', now), ...shown];
      chat.add(shown);
      await tester.pumpAndSettle();

      expect(find.text('1 new message'), findsOneWidget);
      expect(top(tester, body('unsent 30')), before);

      await tester.tap(pill);
      await tester.pumpAndSettle();

      expect(position(tester).pixels, 0);
      expect(pill, findsNothing);
    });

    testWidgets('keeps the pill within a small screen with large text', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 480)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      chat = StreamController();
      addTearDown(chat.close);
      shown = [for (var i = 0; i < 40; i++) message('message $i', now)];
      await pumpChat(tester, stream: chat.stream, textScale: 3);
      chat.add(shown);
      await tester.pumpAndSettle();
      await scrollUp(tester);

      await receive(tester, 'first');

      expect(pill, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('links', () {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    late List<String> opened;
    late bool canOpen;

    Future<void> show(
      WidgetTester tester,
      String text, {
      Stream<FriendLists?>? lists,
    }) async {
      opened = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        opened.add((call.arguments as Map)['url'] as String);
        return canOpen;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await pumpChat(tester, messages: [message(text, now)], lists: lists);
    }

    setUp(() => canOpen = true);

    testWidgets('open in the browser on a tap', (tester) async {
      await show(tester, 'try example.com/cafe tonight');

      await tester.tapOnText(find.textRange.ofSubstring('example.com/cafe'));
      await tester.pumpAndSettle();

      expect(opened, ['https://example.com/cafe']);
      expect(find.text('Something went wrong'), findsNothing);
    });

    testWidgets('leave the rest of the text alone', (tester) async {
      await show(tester, 'try example.com/cafe tonight');

      await tester.tapOnText(find.textRange.ofSubstring('tonight'));

      expect(opened, isEmpty);
    });

    testWidgets('still show the message menu on a long press', (tester) async {
      await show(tester, 'example.com/cafe');

      await tester.longPressAt(
        tester.getTopLeft(body('example.com')) + const Offset(20, 10),
      );
      await tester.pumpAndSettle();

      expect(find.text('Copy text'), findsOneWidget);
      expect(opened, isEmpty);
    });

    testWidgets('say so when nothing can open them', (tester) async {
      canOpen = false;
      await show(tester, 'https://example.com');

      await tester.tapOnText(find.textRange.ofSubstring('example.com'));
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Something went wrong')).dy,
        lessThan(top(tester, find.byType(TextField))),
      );
    });

    testWidgets('say so above the read-only notice', (tester) async {
      canOpen = false;
      await show(
        tester,
        'https://example.com',
        lists: Stream.value(const FriendLists()),
      );
      await tester.pumpAndSettle();

      await tester.tapOnText(find.textRange.ofSubstring('example.com'));
      await tester.pumpAndSettle();

      final below = top(tester, find.text("You can't message this person"));
      final gap =
          below - tester.getBottomLeft(find.text('Something went wrong')).dy;
      expect(gap, greaterThan(0));
      expect(gap, lessThan(64));
    });

    for (final height in [600.0, 800.0]) {
      testWidgets('say so above the keyboard, on a $height high screen', (
        tester,
      ) async {
        tester.view
          ..physicalSize = Size(400, height)
          ..devicePixelRatio = 1
          ..viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.reset);
        canOpen = false;
        await show(tester, 'https://example.com');

        await tester.tapOnText(find.textRange.ofSubstring('example.com'));
        await tester.pumpAndSettle();

        final notice = find.text('Something went wrong');
        final field = top(tester, find.byType(TextField));
        expect(tester.takeException(), isNull);
        expect(
          top(tester, notice),
          greaterThan(tester.getBottomLeft(find.byType(AppBar)).dy),
        );
        expect(tester.getBottomLeft(notice).dy, lessThan(field));
        // Just above the composer, not merely somewhere over it.
        expect(field - tester.getBottomLeft(notice).dy, lessThan(48));
      });
    }

    testWidgets('are offered to screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester, 'try example.com/cafe tonight');

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(RegExp('example.com/cafe tonight')),
        ),
        isSemantics(
          customActions: const [
            CustomSemanticsAction(label: 'Open example.com/cafe'),
            CustomSemanticsAction.overridingAction(
              hint: 'Show options',
              action: SemanticsAction.longPress,
            ),
          ],
        ),
      );
      handle.dispose();
    });
  });

  group('long press', () {
    final copy = find.text('Copy text');
    final discard = find.text('Discard');
    late String? clipboard;

    setUp(() => clipboard = null);

    /// Shows one message and long-presses it.
    Future<MockMessagesRepository> hold(
      WidgetTester tester, {
      bool mine = true,
      MessageStatus status = MessageStatus.sent,
      String text = 'see you there',
      double textScale = 1,
      Offset? at,
    }) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final repository = MockMessagesRepository();
      when(() => repository.discard(any())).thenAnswer((_) async {});
      await pumpChat(
        tester,
        mock: repository,
        textScale: textScale,
        messages: [message(text, now, mine: mine, status: status)],
      );
      await tester.longPressAt(at ?? tester.getCenter(body(text)));
      await tester.pumpAndSettle();
      return repository;
    }

    for (final status in MessageStatus.values) {
      testWidgets('copies the text of a ${status.name} message', (
        tester,
      ) async {
        await hold(tester, status: status);

        await tester.tap(copy);
        await tester.pumpAndSettle();

        expect(clipboard, 'see you there');
        expect(copy, findsNothing);
      });
    }

    for (final status in [MessageStatus.pending, MessageStatus.failed]) {
      testWidgets('discards a ${status.name} message', (tester) async {
        final repository = await hold(tester, status: status);
        final id = 'm${nextId - 1}';

        await tester.tap(discard);
        await tester.pumpAndSettle();

        verify(() => repository.discard(id)).called(1);
        expect(discard, findsNothing);
      });
    }

    for (final mine in [true, false]) {
      final whose = mine ? 'own' : 'received';
      testWidgets('offers no discard on a sent $whose message', (tester) async {
        await hold(tester, mine: mine);

        expect(copy, findsOneWidget);
        expect(discard, findsNothing);
      });
    }

    testWidgets('styles the menu as designed', (tester) async {
      await hold(tester, status: MessageStatus.failed);

      for (final item in [copy, discard]) {
        expect(styleOf(tester, item).fontWeight, FontWeight.w600);
      }
      final row = find.ancestor(of: copy, matching: find.byType(InkWell));
      final icon = find.byIcon(Icons.content_copy_outlined);
      expect(tester.getSize(icon).width, 18);
      expect(tester.getTopLeft(icon).dx - tester.getTopLeft(row).dx, 16);
      expect(tester.getTopLeft(copy).dx - tester.getTopRight(icon).dx, 12);
    });

    testWidgets('vibrates and names the long press', (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final semantics = tester.ensureSemantics();
      await pumpChat(tester, messages: [message('hello', now)]);

      expect(
        tester.getSemantics(body('hello')),
        isSemantics(onLongPressHint: 'Show options'),
      );
      await tester.longPress(body('hello'));
      await tester.pumpAndSettle();

      expect(calls, contains('HapticFeedback.vibrate'));
      semantics.dispose();
    });

    /// The bubble in the list, and not its copy above the menu.
    Finder bubbleOf(String text) => find
        .ancestor(of: body(text).first, matching: find.byType(Container))
        .first;

    testWidgets('puts the menu above a message with room there', (
      tester,
    ) async {
      await hold(tester);

      final menu = find.ancestor(of: copy, matching: find.byType(InkWell));
      expect(
        tester.getBottomLeft(menu).dy,
        lessThan(top(tester, bubbleOf('see you there'))),
      );
    });

    /// The area the bright copy of a held message is clipped to. The nearest
    /// stack is the bubble's own, the next one is the clip.
    Finder clipOf(String text) =>
        find.ancestor(of: body(text).last, matching: find.byType(Stack)).at(1);

    testWidgets('keeps the whole ring around the held newest message', (
      tester,
    ) async {
      await hold(tester, mine: false);
      expect(find.text('Seen'), findsNothing);

      final ring = tester.getRect(
        find
            .ancestor(
              of: body('see you there').last,
              matching: find.byType(DecoratedBox),
            )
            .at(1),
      );
      final clip = tester.getRect(clipOf('see you there'));
      expect(ring.bottom, lessThanOrEqualTo(clip.bottom));
      expect(ring.left, greaterThanOrEqualTo(clip.left));
      expect(ring.right, lessThanOrEqualTo(clip.right));
      expect(ring.top, greaterThanOrEqualTo(clip.top));
      // The ring is 2 wide, 2 away from the bubble.
      final bubble = tester.getRect(bubbleOf('see you there'));
      expect(ring, bubble.inflate(4));
    });

    testWidgets('puts the menu below a message with no room above, and hides '
        'what is scrolled out of the list', (tester) async {
      await pumpChat(
        tester,
        messages: [for (var i = 0; i < 30; i++) message('message $i', now)],
      );
      final list = tester.getRect(find.byType(CustomScrollView));
      // Leaves the oldest partly under the app bar.
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      final oldest = tester.getRect(bubbleOf('message 0'));
      position.jumpTo(
        position.pixels - (oldest.top - list.top) - oldest.height / 2,
      );
      await tester.pump();
      final held = tester.getRect(bubbleOf('message 0'));
      expect(held.top, lessThan(list.top));

      await tester.longPressAt(Offset(held.center.dx, held.bottom - 2));
      await tester.pumpAndSettle();

      final menu = find.ancestor(of: copy, matching: find.byType(InkWell));
      expect(top(tester, menu), greaterThan(held.bottom));
      // Only the bottom edge reaches past the list, by the width of the ring.
      expect(
        tester.getRect(clipOf('message 0')),
        Rect.fromLTRB(list.left, list.top, list.right, list.bottom + 4),
      );
    });

    testWidgets('closes on a tap outside, changing nothing', (tester) async {
      final repository = await hold(tester, status: MessageStatus.failed);

      await tester.tapAt(const Offset(10, 100));
      await tester.pumpAndSettle();

      expect(copy, findsNothing);
      expect(clipboard, isNull);
      verifyNever(() => repository.discard(any()));
    });

    testWidgets('keeps the menu on a small screen with large text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await hold(
        tester,
        status: MessageStatus.failed,
        text: 'word ' * 400,
        textScale: 2,
        // Its middle is above the screen.
        at: const Offset(200, 300),
      );

      expect(tester.takeException(), isNull);
      final screen = Offset.zero & const Size(320, 568);
      for (final item in [copy, discard]) {
        expect(screen.contains(tester.getTopLeft(item)), isTrue);
        expect(screen.contains(tester.getBottomRight(item)), isTrue);
      }
    });
  });

  group('read-only', () {
    final notice = find.text("You can't message this person");
    final menu = find.byTooltip('More options');

    Future<StreamController<FriendLists?>> open(
      WidgetTester tester, {
      List<ChatMessage>? messages,
      MockFriendsRepository? friends,
      FriendLists? initial = friendsWithSam,
      double textScale = 1,
    }) async {
      final lists = StreamController<FriendLists?>();
      addTearDown(lists.close);
      lists.add(initial);
      await pumpChat(
        tester,
        messages: messages ?? [message('see you', now)],
        lists: lists.stream,
        friendsMock: friends,
        textScale: textScale,
      );
      await tester.pumpAndSettle();
      return lists;
    }

    testWidgets('is not the case for a friend', (tester) async {
      await open(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(menu, findsOneWidget);
      expect(notice, findsNothing);
    });

    testWidgets('is not assumed before the lists are cached', (tester) async {
      await open(tester, initial: null);

      expect(find.byType(TextField), findsOneWidget);
      expect(menu, findsNothing);
      expect(notice, findsNothing);
    });

    testWidgets('replaces the composer live, keeping the history', (
      tester,
    ) async {
      final lists = await open(tester);

      lists.add(const FriendLists());
      await tester.pumpAndSettle();

      expect(notice, findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(menu, findsNothing);
      expect(body('see you'), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Sam Rivera'), findsOneWidget);
      expect(find.textContaining('unfriended'), findsNothing);
    });

    testWidgets('ends on re-friending', (tester) async {
      final lists = await open(tester, initial: const FriendLists());
      expect(notice, findsOneWidget);

      lists.add(friendsWithSam);
      await tester.pumpAndSettle();

      expect(notice, findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(menu, findsOneWidget);
    });

    testWidgets('leaves a failed message failed', (tester) async {
      await open(
        tester,
        initial: const FriendLists(),
        messages: [
          message('lost', now, mine: true, status: MessageStatus.failed),
        ],
      );

      expect(body('lost'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('does not invite to say hi', (tester) async {
      await open(tester, initial: const FriendLists(), messages: const []);

      expect(notice, findsOneWidget);
      expect(find.text('Say hi'), findsNothing);
    });

    testWidgets('looks as designed', (tester) async {
      await open(tester, initial: const FriendLists());

      final theme = AppTheme.dark().colorScheme;
      final text = tester.widget<Text>(notice);
      expect(text.style!.color, theme.onSurfaceVariant);
      expect(text.style!.fontSize, 14);
      expect(text.textAlign, TextAlign.center);
      final bar = tester.widget<DecoratedBox>(
        find.ancestor(of: notice, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        (bar.decoration as BoxDecoration).border,
        Border(top: BorderSide(color: theme.surfaceContainer)),
      );
    });

    testWidgets('does not overflow with large text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);

      await open(tester, initial: const FriendLists(), textScale: 3);

      expect(tester.takeException(), isNull);
    });

    testWidgets('follows Unfriend in the app bar, once confirmed', (
      tester,
    ) async {
      final friends = MockFriendsRepository();
      late final StreamController<FriendLists?> lists;
      when(() => friends.unfriend(sam))
          .thenAnswer((_) async => lists.add(const FriendLists()));
      lists = await open(tester, friends: friends);

      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unfriend'));
      await tester.pumpAndSettle();

      expect(find.text('Unfriend Sam Rivera?'), findsOneWidget);
      verifyNever(() => friends.unfriend(sam));

      await tester.tap(find.widgetWithText(FilledButton, 'Unfriend'));
      await tester.pumpAndSettle();

      verify(() => friends.unfriend(sam)).called(1);
      expect(find.byType(Dialog), findsNothing);
      expect(notice, findsOneWidget);
      expect(body('see you'), findsOneWidget);
    });

    testWidgets('draws the app bar menu as designed', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
      // The test font is wider than the bundled one: shrunk, the label leaves
      // the menu at its minimum width.
      await open(tester, textScale: 0.5);

      await tester.tap(menu);
      await tester.pumpAndSettle();

      final rect = tester.getRect(
        find
            .ancestor(
              of: find.text('Unfriend'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(rect.width, 176);
      expect(rect.height, 64);
      expect(rect.right, 348);
      expect(find.byIcon(Icons.person_remove_outlined), findsOneWidget);
    });
  });

  group('seen label', () {
    final seen = find.text('Seen');

    late MockMessagesRepository repository;
    late StreamController<List<ChatMessage>> chat;
    late StreamController<int> pointer;
    late List<ChatMessage> shown;

    ScrollPosition position(WidgetTester tester) =>
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;

    Future<void> open(
      WidgetTester tester,
      List<ChatMessage> messages, {
      int readSeq = 0,
      Stream<FriendLists?>? lists,
      double textScale = 1,
    }) async {
      repository = MockMessagesRepository();
      chat = StreamController();
      pointer = StreamController();
      addTearDown(chat.close);
      addTearDown(pointer.close);
      when(() => repository.watchPeerReadSeq('sam'))
          .thenAnswer((_) => pointer.stream);
      pointer.add(readSeq);
      shown = messages;
      await pumpChat(
        tester,
        mock: repository,
        stream: chat.stream,
        lists: lists,
        textScale: textScale,
      );
      chat.add(shown);
      await tester.pumpAndSettle();
    }

    Future<void> read(WidgetTester tester, int seq) async {
      pointer.add(seq);
      await tester.pumpAndSettle();
    }

    /// Whether the label is between the messages [above] and [below].
    void expectUnder(WidgetTester tester, String above, [String? below]) {
      expect(seen, findsOneWidget);
      expect(
        top(tester, seen),
        greaterThanOrEqualTo(tester.getBottomLeft(body(above)).dy),
      );
      if (below != null) {
        expect(
          tester.getBottomLeft(seen).dy,
          lessThanOrEqualTo(top(tester, body(below))),
        );
      }
    }

    List<ChatMessage> conversation() => [
      message('first', now, mine: true, seq: 1),
      message('second', now, mine: true, seq: 2),
      message('reply', now, seq: 3),
      message('third', now, mine: true, seq: 4),
    ];

    testWidgets('is not there before anything is read', (tester) async {
      await open(tester, conversation());

      expect(seen, findsNothing);
    });

    testWidgets('moves down as the pointer advances', (tester) async {
      await open(tester, conversation(), readSeq: 1);
      expectUnder(tester, 'first', 'second');

      await read(tester, 2);
      expectUnder(tester, 'second', 'reply');

      // Their own message is not one of mine.
      await read(tester, 3);
      expectUnder(tester, 'second', 'reply');

      await read(tester, 4);
      expectUnder(tester, 'third');
    });

    testWidgets('is on the right, muted and without a time', (tester) async {
      await open(tester, conversation(), readSeq: 4);

      final text = tester.widget<Text>(seen);
      expect(text.style!.color, AppTheme.dark().colorScheme.onSurfaceVariant);
      expect(text.style!.fontSize, 11);
      expect(text.style!.fontWeight, FontWeight.w600);
      expect(tester.getSize(seen).height, closeTo(20, 0.001));
      final width = tester.getSize(find.byType(CustomScrollView)).width;
      expect(tester.getTopRight(seen).dx, width - 20);
    });

    testWidgets('is 4 under my bubble, in the gap to the next', (tester) async {
      await open(tester, conversation(), readSeq: 2);
      Rect bubble(String text) => tester.getRect(
        find.ancestor(of: body(text), matching: find.byType(MessageBubble)),
      );

      final mine = bubble('second').bottom;
      expect(top(tester, seen) - mine, closeTo(4, 0.001));
      expect(bubble('reply').top - mine, closeTo(36, 0.001));
    });

    testWidgets('is never under a pending or failed message', (tester) async {
      await open(tester, [
        message('delivered', now, mine: true, seq: 1),
        message('lost', now, mine: true, status: MessageStatus.failed),
        message('waiting', now, mine: true, status: MessageStatus.pending),
      ], readSeq: 9);

      expectUnder(tester, 'delivered', 'lost');
    });

    testWidgets('stays, and still moves, after an unfriend', (tester) async {
      final lists = StreamController<FriendLists?>();
      addTearDown(lists.close);
      lists.add(friendsWithSam);
      await open(tester, conversation(), readSeq: 1, lists: lists.stream);

      lists.add(const FriendLists());
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expectUnder(tester, 'first', 'second');

      await read(tester, 4);
      expectUnder(tester, 'third');
    });

    testWidgets('does not overflow with large text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);

      await open(tester, conversation(), readSeq: 4, textScale: 3);

      expect(tester.takeException(), isNull);
      expect(seen, findsOneWidget);
    });

    group('scrolled up', () {
      Finder numbered(int i) =>
          find.textContaining(RegExp('^message $i(?!\\d)'));

      /// The tops of the messages on screen.
      Map<int, double> onScreen(WidgetTester tester) => {
        for (var i = 0; i < 80; i++)
          if (numbered(i).hitTestable().evaluate().isNotEmpty)
            i: top(tester, numbered(i)),
      };

      void expectUnmoved(WidgetTester tester, Map<int, double> before) {
        for (final MapEntry(key: i, value: y) in before.entries) {
          expect(top(tester, numbered(i)), y, reason: 'message $i');
        }
      }

      /// Message `i` has sequence number `i + 1`.
      List<ChatMessage> sent(int from, int to) => [
        for (var i = from; i < to; i++)
          message('message $i', now, mine: true, seq: i + 1),
      ];

      for (final textScale in [1.0, 2.0]) {
        testWidgets('does not move as the label changes below the screen, '
            'text scale $textScale', (tester) async {
          await open(tester, sent(0, 40), textScale: textScale);
          position(tester).jumpTo(150);
          await tester.pumpAndSettle();
          final before = onScreen(tester);
          expect(before, isNotEmpty);

          // Appearing, moving, and then onto one further down.
          for (final seq in [39, 40]) {
            await read(tester, seq);
            expectUnmoved(tester, before);
          }
        });
      }

      testWidgets('does not move as the label leaves from below the screen', (
        tester,
      ) async {
        // The last one is not read yet, so the label moves down to it from a
        // message that is also below the screen.
        await open(tester, sent(0, 40), readSeq: 38);
        position(tester).jumpTo(200);
        await tester.pumpAndSettle();
        final before = onScreen(tester);

        await read(tester, 40);

        expectUnmoved(tester, before);
      });

      testWidgets('does not move as the label changes above arrived messages', (
        tester,
      ) async {
        await open(tester, sent(0, 40));
        position(tester).jumpTo(100);
        await tester.pumpAndSettle();
        // Sent from another device.
        shown = [...shown, ...sent(40, 70)];
        chat.add(shown);
        await tester.pumpAndSettle();
        // The extent is an estimate until the far end has been laid out.
        for (var i = 0; i < 3; i++) {
          position(tester).jumpTo(position(tester).minScrollExtent + 150);
          await tester.pumpAndSettle();
        }
        final before = onScreen(tester);
        expect(before.keys, everyElement(greaterThan(45)));
        // Just above the screen, where it is still laid out.
        final above = before.keys.reduce((a, b) => a < b ? a : b) - 1;

        await read(tester, above);
        expectUnmoved(tester, before);
        await read(tester, above - 1);
        await read(tester, above);
        expectUnmoved(tester, before);
      });
    });
  });

  group('marking as read', () {
    ChatMessage received(int seq) => ChatMessage(
      id: 'r$seq',
      conversationId: 'c',
      senderId: 'sam',
      body: 'message $seq',
      status: MessageStatus.sent,
      createdAt: now,
      seq: seq,
    );
    final history = [for (var seq = 1; seq <= 30; seq++) received(seq)];

    void lifecycle(WidgetTester tester, List<AppLifecycleState> states) {
      states.forEach(tester.binding.handleAppLifecycleStateChanged);
    }

    const away = [AppLifecycleState.inactive, AppLifecycleState.hidden];
    const back = [AppLifecycleState.inactive, AppLifecycleState.resumed];

    testWidgets('cancels the notification on opening and coming back', (
      tester,
    ) async {
      final mock = MockMessagesRepository();
      when(() => mock.conversationIdWith('sam')).thenReturn('c');
      final notifications = MockNotificationRepository();
      await pumpChat(
        tester,
        messages: history,
        mock: mock,
        status: SyncStatus.offline,
        notificationsMock: notifications,
      );
      await tester.pumpAndSettle();
      verify(() => notifications.cancelChat('c')).called(1);

      lifecycle(tester, away);
      await tester.pump();
      verifyNever(() => notifications.cancelChat(any()));
      lifecycle(tester, back);
      await tester.pumpAndSettle();

      verify(() => notifications.cancelChat('c')).called(1);
    });

    testWidgets('marks the newest message on opening', (tester) async {
      final mock = MockMessagesRepository();
      await pumpChat(tester, messages: history, mock: mock);
      await tester.pumpAndSettle();

      verify(() => mock.markRead('sam', 30)).called(1);
    });

    testWidgets('marks a message that arrives at the bottom', (tester) async {
      final mock = MockMessagesRepository();
      final updates = StreamController<List<ChatMessage>>();
      addTearDown(updates.close);
      await pumpChat(tester, stream: updates.stream, mock: mock);
      updates.add(history);
      await tester.pumpAndSettle();
      clearInteractions(mock);

      updates.add([...history, received(31)]);
      await tester.pumpAndSettle();

      verify(() => mock.markRead('sam', 31)).called(1);
    });

    testWidgets('waits for the bottom while scrolled up', (tester) async {
      final mock = MockMessagesRepository();
      final updates = StreamController<List<ChatMessage>>();
      addTearDown(updates.close);
      await pumpChat(tester, stream: updates.stream, mock: mock);
      updates.add(history);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      clearInteractions(mock);

      updates.add([...history, received(31)]);
      await tester.pumpAndSettle();
      verifyNever(() => mock.markRead(any(), any()));

      await tester.tap(find.byType(NewMessagesPill));
      await tester.pumpAndSettle();
      verify(() => mock.markRead('sam', 31)).called(1);
    });

    testWidgets('marks on scrolling back down', (tester) async {
      final mock = MockMessagesRepository();
      await pumpChat(tester, messages: history, mock: mock);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      clearInteractions(mock);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();

      verify(() => mock.markRead('sam', 30)).called(1);
    });

    testWidgets('marks nothing in the background, until resumed', (
      tester,
    ) async {
      final mock = MockMessagesRepository();
      final updates = StreamController<List<ChatMessage>>();
      addTearDown(updates.close);
      await pumpChat(tester, stream: updates.stream, mock: mock);
      lifecycle(tester, away);

      updates.add(history);
      // Frames still run here, as they may for a moment on a device.
      await tester.pumpAndSettle();
      verifyNever(() => mock.markRead(any(), any()));

      lifecycle(tester, back);
      await tester.pumpAndSettle();
      verify(() => mock.markRead('sam', 30)).called(1);
    });

    testWidgets('marks nothing offline, until reconnected', (tester) async {
      final mock = MockMessagesRepository();
      final changes = StreamController<SyncStatus>.broadcast();
      addTearDown(changes.close);
      var status = SyncStatus.offline;
      await pumpChat(
        tester,
        messages: history,
        mock: mock,
        syncChanges: changes.stream,
        statusNow: () => status,
      );
      await tester.pumpAndSettle();
      verifyNever(() => mock.markRead(any(), any()));

      status = SyncStatus.online;
      changes.add(status);
      await tester.pumpAndSettle();
      verify(() => mock.markRead('sam', 30)).called(1);
    });

    testWidgets('marks nothing under the app bar menu', (tester) async {
      final mock = MockMessagesRepository();
      final updates = StreamController<List<ChatMessage>>();
      addTearDown(updates.close);
      await pumpChat(tester, stream: updates.stream, mock: mock);
      updates.add(history);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      clearInteractions(mock);

      updates.add([...history, received(31)]);
      await tester.pumpAndSettle();
      verifyNever(() => mock.markRead(any(), any()));

      await tester.tapAt(const Offset(10, 300));
      await tester.pumpAndSettle();
      verify(() => mock.markRead('sam', 31)).called(1);
    });
  });
}
