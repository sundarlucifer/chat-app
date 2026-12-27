import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:mocktail/mocktail.dart';

/// Has nothing cached and no remote changes unless a test stubs otherwise.
class MockFriendsRepository extends Mock implements FriendsRepository {
  new() {
    when(watchLists).thenAnswer((_) => Stream.value(null));
    when(refresh).thenAnswer((_) async {});
    when(watchRemoteChanges).thenAnswer((_) => const Stream.empty());
  }
}
