import 'dart:async';

import 'package:chat_app/app.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';
import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';
import '../../helpers/mock_notification_repository.dart';
import '../../helpers/mock_push_repository.dart';

void main() {
  late AppDatabase database;
  late ConnectivityRepository connectivity;
  late MockAuthRepository auth;
  late MockMessagesRepository messages;
  late MockNotificationRepository notifications;
  late StreamController<NotificationTap> taps;
  late bool explained;

  const title = "Don't miss a message";

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(() => auth.signedInUserId).thenReturn('me');
    when(() => auth.sessionExpired).thenAnswer((_) => const Stream.empty());
    when(auth.hasProfile).thenAnswer((_) async => true);
    when(auth.watchProfile).thenAnswer(
      (_) => Stream.value(
        const Profile(username: 'maya_p', displayName: 'Maya Patel'),
      ),
    );
    when(auth.refreshProfile).thenAnswer((_) async {});
    messages = MockMessagesRepository();
    when(() => messages.watchMessages('sam'))
        .thenAnswer((_) => Stream.value(const []));
    taps = StreamController();
    explained = false;
    notifications = MockNotificationRepository();
    when(notifications.watchTaps).thenAnswer((_) => taps.stream);
    when(notifications.shouldExplain).thenAnswer((_) async => !explained);
    when(notifications.markExplained).thenAnswer((_) async => explained = true);
    when(notifications.requestPermission).thenAnswer((_) async {});
    when(notifications.openSettings).thenAnswer((_) async {});
  });

  tearDown(() async {
    await taps.close();
    await connectivity.dispose();
    await database.close();
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ChatApp(
        config: AppConfig.fromValues(
          supabaseUrl: 'http://10.0.2.2:54321',
          supabaseAnonKey: 'key',
        ),
        database: database,
        connectivity: connectivity,
        auth: auth,
        friends: MockFriendsRepository(),
        messages: messages,
        push: MockPushRepository(),
        notifications: notifications,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('explains the permission on the first visit to Chats', (
    tester,
  ) async {
    await start(tester);

    expect(find.text(title), findsOneWidget);
    expect(
      find.text(
        'Turn on notifications to hear about new messages and friend requests.',
      ),
      findsOneWidget,
    );
    verifyNever(notifications.requestPermission);
  });

  testWidgets('shows nothing when there is nothing to explain', (tester) async {
    explained = true;

    await start(tester);

    expect(find.text(title), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('"Turn on" shows the system prompt, then returns to Chats', (
    tester,
  ) async {
    final answer = Completer<void>();
    when(notifications.requestPermission).thenAnswer((_) => answer.future);
    await start(tester);

    await tester.tap(find.text('Turn on'));
    await tester.pump();

    verify(notifications.requestPermission).called(1);
    expect(explained, isTrue);
    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);

    answer.complete();
    await tester.pumpAndSettle();

    expect(find.text(title), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('"Not now" never asks again', (tester) async {
    await start(tester);

    await tap(tester, find.text('Not now'));

    expect(explained, isTrue);
    expect(find.text(title), findsNothing);
    verifyNever(notifications.requestPermission);

    // The Friends lists never load here, so their spinner never settles.
    await tester.tap(find.text('Friends'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tap(tester, find.text('Chats').last);
    expect(find.text(title), findsNothing);
  });

  testWidgets('leaving with back counts as the ask', (tester) async {
    await start(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(title), findsNothing);
    expect(explained, isTrue);
  });

  testWidgets('waits until a chat opened by a tap is left', (tester) async {
    final explain = Completer<bool>();
    when(notifications.shouldExplain).thenAnswer((_) => explain.future);
    await start(tester);
    taps.add(
      const MessageTap(
        recipientId: 'me',
        senderId: 'sam',
        senderName: 'Sam Rivera',
      ),
    );
    await tester.pumpAndSettle();

    explain.complete(true);
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);

    await tap(tester, find.byType(BackButton));
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('Settings has the row while notifications are off', (
    tester,
  ) async {
    explained = true;
    var off = true;
    when(notifications.areOff).thenAnswer((_) async => off);
    await start(tester);
    await tap(tester, find.byTooltip('Settings'));

    await tap(tester, find.text('Notifications are off'));
    expect(find.text('Open system settings'), findsOneWidget);
    verify(notifications.openSettings).called(1);

    // The user turns them on in the system settings and comes back.
    off = false;
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();

    expect(find.text('Notifications are off'), findsNothing);
  });

  testWidgets('Settings has no row while notifications are on', (tester) async {
    explained = true;
    await start(tester);

    await tap(tester, find.byTooltip('Settings'));

    expect(find.text('Maya Patel'), findsOneWidget);
    expect(find.text('Notifications are off'), findsNothing);
  });
}
