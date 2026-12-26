import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/login_screen.dart';
import 'package:chat_app/auth/ui/verify_email_screen.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const email = 'maya@example.com';
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.isEmailRegistered(any())).thenAnswer((_) async => false);
    when(() => auth.requestCode(any())).thenAnswer((_) async {});
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    final router = createRouter(auth: auth, initialLocation: AppRoutes.signUp);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<AuthRepository>.value(
        value: auth,
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
  }

  Future<void> submit(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester) => tester.widget(find.byType(TextField));

  bool buttonEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('starts with an empty field and a disabled button', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Say hello'), findsOneWidget);
    expect(
      find.text("We'll send a 6-digit code to this address."),
      findsOneWidget,
    );
    expect(buttonEnabled(tester), isFalse);
    // The footer sits at the bottom without making the screen scroll.
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.maxScrollExtent, 0);
  });

  testWidgets('shows an inline error for an invalid email', (tester) async {
    await pumpScreen(tester);

    await submit(tester, 'maya@');

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    verifyZeroInteractions(auth);
  });

  testWidgets('shows a spinner and locks the field while submitting', (
    tester,
  ) async {
    final reply = Completer<bool>();
    when(() => auth.isEmailRegistered(any())).thenAnswer((_) => reply.future);
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), email);
    await tester.pump();
    await tester.tap(find.text('Send code'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(field(tester).readOnly, isTrue);
    reply.complete(false);
    await tester.pumpAndSettle();
  });

  testWidgets('goes to Verify email, and back keeps the email', (tester) async {
    await pumpScreen(tester);

    await submit(tester, email);

    expect(
      tester.widget<VerifyEmailScreen>(find.byType(VerifyEmailScreen)).email,
      email,
    );
    verify(() => auth.requestCode(email)).called(1);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(email), findsOneWidget);

    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
  });

  testWidgets('a registered email offers Login and sends no code', (
    tester,
  ) async {
    when(() => auth.isEmailRegistered(any())).thenAnswer((_) async => true);
    await pumpScreen(tester);

    await submit(tester, email);

    expect(find.text('This email already has an account'), findsOneWidget);
    expect(
      find.text("We'll send a 6-digit code to this address."),
      findsNothing,
    );
    final label = DefaultTextStyle.of(tester.element(find.text('Email')));
    expect(
      label.style.color,
      Theme.of(tester.element(find.byType(TextField))).colorScheme.error,
    );
    verifyNever(() => auth.requestCode(any()));

    await tester.tap(find.text('Log in instead'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('the footer link goes to Login', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('offline keeps the email and can be retried', (tester) async {
    when(() => auth.isEmailRegistered(any()))
        .thenThrow(const NetworkException());
    await pumpScreen(tester);

    await submit(tester, email);

    expect(find.text('No connection'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    expect(field(tester).enabled, isFalse);
    expect(buttonEnabled(tester), isFalse);

    when(() => auth.isEmailRegistered(any())).thenAnswer((_) async => false);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
  });

  testWidgets('a server error keeps the email editable', (tester) async {
    when(() => auth.isEmailRegistered(any()))
        .thenThrow(const ServerException());
    await pumpScreen(tester);

    await submit(tester, email);

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text("That's on our side. Try again."), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    expect(field(tester).enabled, isTrue);
    expect(buttonEnabled(tester), isTrue);

    await tester.enterText(find.byType(TextField), 'a$email');
    await tester.pump();
    expect(find.text('Something went wrong'), findsNothing);
  });

  testWidgets('Verify email without an address returns to step 1', (
    tester,
  ) async {
    await pumpScreen(tester);

    tester.element(find.byType(TextField)).go(AppRoutes.verifyEmail);
    await tester.pumpAndSettle();

    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(find.text('Say hello'), findsOneWidget);
  });

  testWidgets('fits a small screen with large text and the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    when(() => auth.isEmailRegistered(any())).thenAnswer((_) async => true);
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), email);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
