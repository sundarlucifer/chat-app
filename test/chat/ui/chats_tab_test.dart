import 'dart:async';

import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/chats_tab.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/chat/ui/widgets/chat_row.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';
import '../../helpers/pump_themed.dart';

void main() {
  ChatSummary chat(
    String peerId, {
    String? name,
    String body = 'hi',
    MessageStatus status = MessageStatus.sent,
    int unread = 0,
  }) => ChatSummary(
    peerId: peerId,
    unreadCount: unread,
    peerName: name,
    lastMessage: ChatMessage(
      id: 'm-$peerId',
      conversationId: 'c-$peerId',
      senderId: peerId,
      body: body,
      status: status,
      createdAt: clock.now(),
    ),
  );

  late MockMessagesRepository messages;

  setUp(() => messages = MockMessagesRepository());

  Future<void> pumpTab(WidgetTester tester) async {
    await tester.pumpThemed(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<MessagesRepository>.value(value: messages),
          RepositoryProvider<FriendsRepository>.value(
            value: MockFriendsRepository(),
          ),
        ],
        child: ChatsTab(onFindFriends: () {}),
      ),
    );
    await tester.pump();
  }

  void cached(List<ChatSummary>? chats) =>
      when(messages.watchChats).thenAnswer((_) => Stream.value(chats));

  testWidgets('lists the chats in order with name and preview', (tester) async {
    cached([
      chat('sam', name: 'Sam Rio', body: 'see\nyou'),
      chat('dana', name: 'Dana Kim'),
    ]);
    await pumpTab(tester);

    expect(find.byType(ChatRow), findsNWidgets(2));
    expect(find.text('see you'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sam Rio')).dy,
      lessThan(tester.getTopLeft(find.text('Dana Kim')).dy),
    );
    expect(find.byIcon(Icons.schedule), findsNothing);
    expect(find.text('!'), findsNothing);
  });

  testWidgets('marks a pending and a failed newest message', (tester) async {
    cached([
      chat('sam', status: MessageStatus.pending),
      chat('dana', status: MessageStatus.failed),
    ]);
    await pumpTab(tester);

    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(find.text('!'), findsOneWidget);
    expect(find.text('Unknown user'), findsNWidgets(2));
  });

  Future<void> pumpRow(
    WidgetTester tester,
    ChatSummary summary, {
    required double width,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: ListView(
            children: [ChatRow(chat: summary, onTap: () {})],
          ),
        ),
      ),
    );
  }

  testWidgets('badges a chat with unread messages, capped at 99+', (
    tester,
  ) async {
    cached([
      chat('a'),
      chat('b', unread: 1),
      chat('c', unread: 99),
      chat('d', unread: 100),
    ]);
    await pumpTab(tester);

    expect(find.byType(Badge), findsNWidgets(3));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('99'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('1 unread message')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'99\+ unread messages')),
      findsOneWidget,
    );
  });

  testWidgets('updates the badge as the count changes', (tester) async {
    final chats = StreamController<List<ChatSummary>?>();
    addTearDown(chats.close);
    when(messages.watchChats).thenAnswer((_) => chats.stream);
    await pumpTab(tester);

    chats.add([chat('sam', unread: 2)]);
    await tester.pump();
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    chats.add([chat('sam')]);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Badge), findsNothing);
  });

  testWidgets('fits the badge in a narrow row at large text', (tester) async {
    final summary = chat('sam', name: 'Sam ' * 10, unread: 500);
    await pumpRow(tester, summary, width: 320, textScale: 2);

    expect(find.text('99+'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the text in place as a chat is read', (tester) async {
    Future<double> nameOffset(int unread) async {
      await pumpRow(tester, chat('sam', unread: unread), width: 360);
      return tester.getTopLeft(find.text('Unknown user')).dy -
          tester.getTopLeft(find.byType(ChatRow)).dy;
    }

    final read = await nameOffset(0);

    expect(await nameOffset(2), read);
  });

  testWidgets('stops the preview before the time', (tester) async {
    final summary = chat('sam', name: 'Sam', body: 'a long message ' * 10);
    await pumpRow(tester, summary, width: 360);

    final time = find.textContaining(RegExp(r'\d:\d\d'));
    expect(
      tester.getTopRight(find.textContaining('a long message')).dx,
      lessThanOrEqualTo(tester.getTopLeft(time).dx - 14),
    );
  });

  testWidgets('moves the time under the preview at large text', (tester) async {
    final summary = chat('sam', name: 'Sam', body: 'hello');
    await pumpRow(tester, summary, width: 320, textScale: 2);

    final time = find.textContaining(RegExp(r'\d:\d\d'));
    expect(
      tester.getTopLeft(time).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('hello')).dy),
    );
    expect(tester.getTopRight(find.text('Sam')).dx, lessThanOrEqualTo(296));
    expect(
      tester.renderObject<RenderParagraph>(find.text('Sam')).didExceedMaxLines,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a spinner with nothing cached', (tester) async {
    cached(null);
    await pumpTab(tester);

    expect(find.byType(LoadingView), findsOneWidget);
  });

  testWidgets('offers a retry after a first load that failed', (tester) async {
    cached(null);
    when(messages.refresh).thenAnswer((_) async => throw Exception('down'));
    await pumpTab(tester);

    expect(find.textContaining('down'), findsNothing);
    when(messages.refresh).thenAnswer((_) async {});
    await tester.tap(find.text('Try again'));
    await tester.pump();

    expect(find.byType(LoadingView), findsOneWidget);
    verify(messages.refresh).called(2);
  });

  testWidgets('words the time of a chat by its age', (tester) async {
    // A Wednesday.
    final now = DateTime(2026, 5, 13, 12);
    var labels = <String>[];
    await tester.pumpThemed(
      Builder(
        builder: (context) {
          labels = withClock(Clock.fixed(now), () {
            return [
              for (final at in [
                DateTime(2026, 5, 13, 9, 38),
                DateTime(2026, 5, 12, 23),
                DateTime(2026, 5, 10, 8),
                DateTime(2026, 5, 6, 8),
                DateTime(2025, 12, 12),
              ])
                chatTime(context, at),
            ];
          });
          return const SizedBox();
        },
      ),
    );

    expect(labels, ['9:38 AM', 'Yesterday', 'Sunday', '6 May', '12 Dec 2025']);
  });
}
