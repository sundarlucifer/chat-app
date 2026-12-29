import 'package:chat_app/push/data/notification_repository.dart';
import 'package:mocktail/mocktail.dart';

/// Has no taps and cancels nothing unless a test stubs otherwise.
class MockNotificationRepository extends Mock
    implements NotificationRepository {
  new() {
    when(watchTaps).thenAnswer((_) => const Stream.empty());
    when(() => cancelChat(any())).thenAnswer((_) async {});
  }
}
