import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:mocktail/mocktail.dart';

/// Has nothing to send or fetch, the whole of each chat and no remote changes
/// unless a test stubs otherwise.
class MockMessagesRepository extends Mock implements MessagesRepository {
  new() {
    when(flush).thenAnswer((_) async {});
    when(() => markRead(any(), any())).thenAnswer((_) async {});
    when(refresh).thenAnswer((_) async {});
    when(watchRemoteChanges).thenAnswer((_) => const Stream.empty());
    when(watchChats).thenAnswer((_) => Stream.value(const []));
    when(() => watchPeer(any()))
        .thenAnswer((_) => Stream.value((name: null, username: null)));
    when(() => watchPeerReadSeq(any())).thenAnswer((_) => Stream.value(0));
    when(() => watchHistory(any())).thenAnswer(
      (_) => Stream.value(const ChatHistory(fetched: true, hasOlder: false)),
    );
  }
}
