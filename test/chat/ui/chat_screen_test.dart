import 'dart:async';

import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/chat_screen.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';

class _MockSyncCubit extends Mock implements SyncCubit;

void main() {
  // A Friday.
  final now = DateTime(2026, 5, 15, 12);

  var nextId = 0;
  ChatMessage message(
    String body,
    DateTime at, {
    bool mine = false,
    MessageStatus status = MessageStatus.sent,
  }) => ChatMessage(
    id: 'm${nextId++}',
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
    bool use24Hours = true,
    double textScale = 1,
  }) async {
    final repository = MockMessagesRepository();
    when(() => repository.watchMessages('sam')).thenAnswer(
      (_) => messages == null ? const Stream.empty() : Stream.value(messages),
    );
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
    final sync = _MockSyncCubit();
    when(() => sync.state).thenReturn(status);
    when(() => sync.stream).thenAnswer((_) => const Stream.empty());
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          key: UniqueKey(),
          providers: [
            RepositoryProvider<MessagesRepository>.value(value: repository),
            RepositoryProvider<FriendsRepository>.value(value: friends),
          ],
          child: BlocProvider<SyncCubit>.value(
            value: sync,
            child: MaterialApp(
              theme: AppTheme.dark(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  alwaysUse24HourFormat: use24Hours,
                  textScaler: TextScaler.linear(textScale),
                ),
                child: child!,
              ),
              home: const ChatScreen(peerId: 'sam'),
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
  });
}
