import 'package:chat_app/push/data/push_repository.dart';
import 'package:mocktail/mocktail.dart';

/// Registers nothing and never refreshes its token.
class MockPushRepository extends Mock implements PushRepository {
  new() {
    when(registration).thenReturn(() async {});
    when(watchTokenRefresh).thenAnswer((_) => const Stream.empty());
  }
}
