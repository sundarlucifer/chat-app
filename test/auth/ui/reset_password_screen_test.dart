import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/code_input.dart';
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

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.requestResetCode(any())).thenAnswer((_) async {});
    when(() => auth.verifyResetCode(any(), any()))
        .thenAnswer((_) async => true);
    when(() => auth.setPassword(any())).thenAnswer((_) async {});
    when(() => auth.hasProfile()).thenAnswer((_) async => true);
    when(() => auth.signedInEmail).thenReturn(email);
  });

  Future<void> pumpScreen(WidgetTester tester, {String? location}) async {
    final router = createRouter(
      auth: auth,
      initialLocation: location ?? AppRoutes.resetPasswordFor(email),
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

  Finder inside(Type type) =>
      find.descendant(of: find.byType(type), matching: find.byType(TextField));

  final passwordField = find.widgetWithText(TextField, 'New password');

  Future<void> fill(
    WidgetTester tester, {
    String code = '482913',
    String password = 'new-password',
  }) async {
    await tester.enterText(inside(CodeInput), code);
    await tester.enterText(passwordField, password);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
  }

  bool buttonEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('shows the address, the countdown and a disabled button', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text(email), findsOneWidget);
    expect(find.text('Resend in 1:00'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(buttonEnabled(tester), isFalse);
  });

  testWidgets('without an address it goes back to ask for one', (tester) async {
    await pumpScreen(tester, location: AppRoutes.resetPassword);
    await tester.pumpAndSettle();

    expect(find.text('Forgot your password?'), findsOneWidget);
  });

  testWidgets('saves the password and opens chats', (tester) async {
    await pumpScreen(tester);
    await fill(tester);

    await save(tester);

    verify(() => auth.setPassword('new-password')).called(1);
    expect(find.text('Save password'), findsNothing);
    expect(find.text('Chats'), findsWidgets);
  });

  testWidgets('an unfinished account goes to account details', (tester) async {
    when(() => auth.hasProfile()).thenAnswer((_) async => false);
    await pumpScreen(tester);
    await fill(tester);

    await save(tester);

    expect(find.text('Step 3 of 3'), findsOneWidget);
  });

  testWidgets('a rejected code waits to be edited', (tester) async {
    when(() => auth.verifyResetCode(any(), any()))
        .thenAnswer((_) async => false);
    await pumpScreen(tester);
    await fill(tester);

    await save(tester);

    expect(find.text("That code didn't work"), findsOneWidget);
    expect(tester.widget<CodeInput>(find.byType(CodeInput)).hasError, isTrue);
    expect(buttonEnabled(tester), isFalse);

    await tester.enterText(inside(CodeInput), '48291');
    await tester.pump();

    expect(find.text("That code didn't work"), findsNothing);
  });

  testWidgets('a weak password is flagged until edited', (tester) async {
    await pumpScreen(tester);
    await fill(tester, password: 'secret');

    await save(tester);

    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    expect(buttonEnabled(tester), isFalse);
    verifyNever(() => auth.verifyResetCode(any(), any()));

    await tester.enterText(passwordField, 'secrets!');
    // The field fades the error out.
    await tester.pumpAndSettle();

    expect(find.text('Use at least 8 characters.'), findsNothing);
    expect(buttonEnabled(tester), isTrue);
  });

  testWidgets('a password over 72 bytes is flagged', (tester) async {
    await pumpScreen(tester);
    await fill(tester, password: 'a' * 73);

    await save(tester);

    expect(find.text("That's too long. Use a shorter one."), findsOneWidget);
  });

  testWidgets('offline disables the form and can be retried', (tester) async {
    when(() => auth.setPassword(any())).thenThrow(const NetworkException());
    await pumpScreen(tester);
    await fill(tester);

    await save(tester);

    expect(find.text('No connection'), findsOneWidget);
    expect(tester.widget<TextField>(passwordField).enabled, isFalse);
    expect(buttonEnabled(tester), isFalse);

    when(() => auth.setPassword(any())).thenAnswer((_) async {});
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Chats'), findsWidgets);
    verify(() => auth.verifyResetCode(any(), any())).called(1);
  });

  testWidgets('system back waits while saving', (tester) async {
    final request = Completer<bool>();
    when(() => auth.verifyResetCode(any(), any()))
        .thenAnswer((_) => request.future);
    await pumpScreen(tester);
    await fill(tester);

    await tester.tap(find.text('Save password'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(find.text('Enter the code sent to'), findsOneWidget);
    request.complete(false);
    await tester.pumpAndSettle();
  });

  testWidgets('a resent code clears the old one', (tester) async {
    await pumpScreen(tester);
    await fill(tester);
    await tester.pump(const Duration(seconds: 60));

    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();

    expect(find.text('New code sent'), findsOneWidget);
    expect(
      tester.widget<TextField>(inside(CodeInput)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('fits large text with the keyboard open', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpScreen(tester);

    expect(tester.takeException(), isNull);
  });
}
