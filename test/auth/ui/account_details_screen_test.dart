import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';
import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';
import '../../helpers/mock_notification_repository.dart';
import '../../helpers/mock_push_repository.dart';

void main() {
  const email = 'maya@example.com';
  late MockAuthRepository auth;

  Future<bool> completeSignUp() => auth.completeSignUp(
    password: any(named: 'password'),
    displayName: any(named: 'displayName'),
    username: any(named: 'username'),
  );

  setUp(() {
    auth = MockAuthRepository();
    when(completeSignUp).thenAnswer((_) async => true);
    when(() => auth.signedInEmail).thenReturn(email);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    final router = createRouter(
      auth: auth,
      initialLocation: AppRoutes.accountDetails,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: auth),
          RepositoryProvider<ConnectivityRepository>(
            create: (_) =>
                ConnectivityRepository(hasNetwork: const Stream.empty()),
            dispose: (repository) => unawaited(repository.dispose()),
          ),
          RepositoryProvider<FriendsRepository>.value(
            value: MockFriendsRepository(),
          ),
          RepositoryProvider<MessagesRepository>.value(
            value: MockMessagesRepository(),
          ),
          RepositoryProvider<NotificationRepository>.value(
            value: MockNotificationRepository(),
          ),
          RepositoryProvider<PushRepository>.value(value: MockPushRepository()),
        ],
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
  }

  Finder input(String label) => find.widgetWithText(TextField, label);

  TextField field(WidgetTester tester, String label) =>
      tester.widget(input(label));

  Future<void> fill(
    WidgetTester tester, {
    String password = 'correct horse',
    String name = 'Maya Patel',
    String username = 'maya_p',
  }) async {
    await tester.enterText(input('Password'), password);
    await tester.enterText(input('Display name'), name);
    await tester.enterText(input('Username'), username);
    await tester.pump();
  }

  Future<void> create(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Create account'));
    await tester.pump();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
  }

  bool buttonEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('starts empty, with hints and a disabled button', (tester) async {
    await pumpScreen(tester);

    expect(find.text('Step 3 of 3'), findsOneWidget);
    expect(find.text('Almost there'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text("Permanent. You can't change it later."), findsOneWidget);
    expect(buttonEnabled(tester), isFalse);
  });

  testWidgets('shows and hides the password', (tester) async {
    await pumpScreen(tester);
    expect(field(tester, 'Password').obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(field(tester, 'Password').obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(field(tester, 'Password').obscureText, isTrue);
  });

  testWidgets('lowercases the username as it is typed', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(input('Username'), 'Maya_P');

    expect(field(tester, 'Username').controller!.text, 'maya_p');
  });

  testWidgets('shows field errors without a request', (tester) async {
    await pumpScreen(tester);
    await fill(tester, password: 'short1', name: ' ', username: 'maya.p');

    await create(tester);

    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(find.text('Enter 1–30 characters.'), findsOneWidget);
    expect(find.text('Use 3–20 characters: a–z, 0–9 or _'), findsOneWidget);
    verifyNever(completeSignUp);
  });

  testWidgets('says when the password is too long', (tester) async {
    await pumpScreen(tester);
    await fill(tester, password: 'a' * 73);

    await create(tester);

    expect(find.text("That's too long. Use a shorter one."), findsOneWidget);
  });

  testWidgets('a taken username can be changed, then enters the app', (
    tester,
  ) async {
    when(completeSignUp).thenAnswer((_) async => false);
    await pumpScreen(tester);
    await fill(tester);
    await create(tester);

    expect(find.text('That username is taken.'), findsOneWidget);

    when(completeSignUp).thenAnswer((_) async => true);
    await tester.enterText(input('Username'), 'maya_2');
    await tester.pumpAndSettle();
    expect(find.text('That username is taken.'), findsNothing);
    await create(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('locks the form while submitting', (tester) async {
    final reply = Completer<bool>();
    when(completeSignUp).thenAnswer((_) => reply.future);
    await pumpScreen(tester);
    await fill(tester);

    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(field(tester, 'Password').readOnly, isTrue);
    expect(
      tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Use a different email'),
          )
          .enabled,
      isFalse,
    );
    reply.complete(true);
    await tester.pumpAndSettle();
  });

  testWidgets('offline, disables the form and waits for a retry', (
    tester,
  ) async {
    when(completeSignUp).thenThrow(const NetworkException());
    await pumpScreen(tester);
    await fill(tester);
    await create(tester);

    expect(find.text('No connection'), findsOneWidget);
    expect(field(tester, 'Username').enabled, isFalse);
    expect(buttonEnabled(tester), isFalse);

    when(completeSignUp).thenAnswer((_) async => true);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('does not overflow with large text and a keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    when(completeSignUp).thenThrow(const NetworkException());
    await pumpScreen(tester);

    await fill(tester);
    await create(tester);

    expect(find.text('No connection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a different email signs out and starts over', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Use a different email'));
    await tester.pumpAndSettle();

    expect(find.text('Say hello'), findsOneWidget);
    verify(() => auth.signOutLocally()).called(1);
  });
}
