import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/chats_tab.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/chat/ui/widgets/chat_row.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_messages_repository.dart';
import '../../helpers/pump_themed.dart';

void main() {
  ChatSummary chat(
    String peerId, {
    String? name,
    String body = 'hi',
    MessageStatus status = MessageStatus.sent,
  }) => ChatSummary(
    peerId: peerId,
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
      RepositoryProvider<MessagesRepository>.value(
        value: messages,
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
