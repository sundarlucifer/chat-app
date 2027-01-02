import 'package:chat_app/push/data/push_repository.dart';
import 'package:mocktail/mocktail.dart';

/// Registers nothing, never refreshes its token and receives no push.
class MockPushRepository extends Mock implements PushRepository {
  new() {
    when(registration).thenReturn(() async {});
    when(watchTokenRefresh).thenAnswer((_) => const Stream.empty());
    when(watchForegroundPushes).thenAnswer((_) => const Stream.empty());
  }
}
