import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/app_button.dart';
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
  late MockAuthRepository auth;

  Future<bool> logIn() => auth.logIn(any(), any());

  setUp(() {
    auth = MockAuthRepository();
    when(logIn).thenAnswer((_) async => true);
    when(auth.hasProfile).thenAnswer((_) async => true);
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    String location = AppRoutes.login,
  }) async {
    final router = createRouter(auth: auth, initialLocation: location);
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

  AppButton button(WidgetTester tester) =>
      tester.widget(find.byType(AppButton));

  Future<void> submit(WidgetTester tester) async {
    await tester.enterText(input('Email'), 'maya@example.com');
    await tester.enterText(input('Password'), 'correct horse');
    await tester.pump();
    await tester.tap(find.text('Log in'));
    await tester.pump();
  }

  testWidgets('cannot submit until both fields are filled', (tester) async {
    await pumpScreen(tester);
    expect(button(tester).onPressed, isNull);

    await tester.enterText(input('Email'), 'maya@example.com');
    await tester.pump();
    expect(button(tester).onPressed, isNull);

    await tester.enterText(input('Password'), 'x');
    await tester.pump();
    expect(button(tester).onPressed, isNotNull);
  });

  testWidgets('shows and hides the password', (tester) async {
    await pumpScreen(tester);
    expect(field(tester, 'Password').obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    expect(field(tester, 'Password').obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('shows progress while submitting', (tester) async {
    final pending = Completer<bool>();
    when(logIn).thenAnswer((_) => pending.future);
    await pumpScreen(tester);

    await submit(tester);

    expect(button(tester).inProgress, isTrue);
    expect(field(tester, 'Email').readOnly, isTrue);
    pending.complete(false);
    await tester.pumpAndSettle();
  });

  testWidgets('system back waits for a login in flight', (tester) async {
    final pending = Completer<bool>();
    when(logIn).thenAnswer((_) => pending.future);
    await pumpScreen(tester, location: AppRoutes.signUp);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await submit(tester);

    await tester.binding.handlePopRoute();
    // The spinner never settles: start the transition, then finish it.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Welcome back'), findsOneWidget);
    pending.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('system back returns to sign up after a failure', (tester) async {
    when(logIn).thenAnswer((_) async => false);
    await pumpScreen(tester, location: AppRoutes.signUp);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await submit(tester);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets('shows an error for wrong credentials', (tester) async {
    when(logIn).thenAnswer((_) async => false);
    await pumpScreen(tester);

    await submit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Wrong email or password'), findsOneWidget);
    expect(find.text('Check both and retype them.'), findsOneWidget);
  });

  testWidgets('offline disables the form until retried', (tester) async {
    when(logIn).thenAnswer((_) async => throw const NetworkException());
    await pumpScreen(tester);

    await submit(tester);
    await tester.pumpAndSettle();

    expect(find.text('No connection'), findsOneWidget);
    expect(field(tester, 'Email').enabled, isFalse);
    expect(field(tester, 'Password').enabled, isFalse);
    expect(button(tester).onPressed, isNull);

    when(logIn).thenAnswer((_) async => false);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password'), findsOneWidget);
  });

  testWidgets('a finished account opens Chats', (tester) async {
    await pumpScreen(tester);

    await submit(tester);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('an unfinished account opens Account details', (tester) async {
    when(auth.hasProfile).thenAnswer((_) async => false);
    await pumpScreen(tester);

    await submit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Almost there'), findsOneWidget);
  });

  testWidgets('leads to sign up', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets('leads to forgot password', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Forgot your password?'), findsOneWidget);
  });

  final outcomes = <String, (Future<bool> Function(), String)>{
    'offline': (() async => throw const NetworkException(), 'No connection'),
    'server error': (
      () async => throw const ServerException(),
      'Something went wrong',
    ),
    'wrong credentials': (() async => false, 'Wrong email or password'),
  };

  for (final MapEntry(key: name, value: (answer, notice)) in outcomes.entries) {
    testWidgets('$name fits large text with the keyboard open', (tester) async {
      when(logIn).thenAnswer((_) => answer());
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpScreen(tester);
      await tester.enterText(input('Email'), 'maya@example.com');
      await tester.enterText(input('Password'), 'correct horse');
      await tester.pump();

      await tester.ensureVisible(find.text('Log in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.text(notice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
