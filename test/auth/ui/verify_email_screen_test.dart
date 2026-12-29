import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/code_input.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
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
    when(() => auth.requestCode(any())).thenAnswer((_) async {});
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => true);
    when(() => auth.hasProfile()).thenAnswer((_) async => false);
    when(() => auth.signedInEmail).thenReturn(email);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    final router = createRouter(
      auth: auth,
      initialLocation: AppRoutes.verifyEmailFor(email),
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

  Future<void> enter(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(TextField), code);
    await tester.pump();
  }

  Future<void> verifyCode(WidgetTester tester) async {
    await enter(tester, '482913');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester) => tester.widget(find.byType(TextField));

  bool buttonEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  bool linkEnabled(WidgetTester tester, String label) =>
      tester.widget<TextButton>(find.widgetWithText(TextButton, label)).enabled;

  /// The cells and their digits are drawn in the error color.
  void expectRejectedLook(WidgetTester tester) {
    expect(tester.widget<CodeInput>(find.byType(CodeInput)).hasError, isTrue);
    final digit = tester.widget<Text>(
      find.descendant(of: find.byType(CodeInput), matching: find.text('9')),
    );
    expect(digit.style!.color, AppTheme.dark().colorScheme.error);
  }

  testWidgets('shows the address, the countdown and a disabled button', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Step 2 of 3'), findsOneWidget);
    expect(find.text('Check your email'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(email)).style!.fontWeight,
      FontWeight.w600,
    );
    expect(linkEnabled(tester, 'Resend in 1:00'), isFalse);
    expect(buttonEnabled(tester), isFalse);

    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Resend in 0:45'), findsOneWidget);
  });

  testWidgets('takes six digits only', (tester) async {
    await pumpScreen(tester);

    await enter(tester, '4a8');
    expect(field(tester).controller!.text, '48');
    expect(buttonEnabled(tester), isFalse);
    await enter(tester, '4829137');
    expect(field(tester).controller!.text, '482913');
    expect(buttonEnabled(tester), isTrue);
  });

  testWidgets('a valid code opens account details', (tester) async {
    await pumpScreen(tester);

    await verifyCode(tester);

    expect(find.text('Almost there'), findsOneWidget);
    verify(() => auth.verifyCode(email, '482913')).called(1);
  });

  testWidgets('an account with a profile enters the app', (tester) async {
    when(() => auth.hasProfile()).thenAnswer((_) async => true);
    await pumpScreen(tester);

    await verifyCode(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('spins while verifying', (tester) async {
    final reply = Completer<bool>();
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) => reply.future);
    await pumpScreen(tester);

    await enter(tester, '482913');
    await tester.tap(find.text('Verify'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(field(tester).readOnly, isTrue);
    reply.complete(true);
    await tester.pumpAndSettle();
  });

  testWidgets('shows a wrong code until it is edited', (tester) async {
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);
    await pumpScreen(tester);

    await verifyCode(tester);

    expect(find.text("That code isn't right"), findsOneWidget);
    expect(buttonEnabled(tester), isFalse);
    expectRejectedLook(tester);
    await enter(tester, '48291');
    expect(find.text("That code isn't right"), findsNothing);
  });

  testWidgets('shows an expired code and offers a new one', (tester) async {
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);
    await pumpScreen(tester);
    await tester.pump(const Duration(hours: 1, seconds: 1));

    await verifyCode(tester);

    expect(find.text('That code expired'), findsOneWidget);
    expect(find.text("That code isn't right"), findsNothing);
    expect(buttonEnabled(tester), isFalse);
    expectRejectedLook(tester);

    await tester.tap(find.text('Send a new code'));
    await tester.pump();
    verify(() => auth.requestCode(email)).called(1);
    expect(find.text('New code sent'), findsOneWidget);
  });

  testWidgets('the keyboard cannot resubmit a rejected code', (tester) async {
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);
    await pumpScreen(tester);
    await verifyCode(tester);

    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    verify(() => auth.verifyCode(any(), any())).called(1);
    expect(find.text("That code isn't right"), findsOneWidget);
  });

  testWidgets('a resend clears the code and says so', (tester) async {
    await pumpScreen(tester);
    await enter(tester, '482');
    await tester.pump(const Duration(seconds: 60));

    await tester.tap(find.text('Resend code'));
    await tester.pump();

    expect(find.text('New code sent'), findsOneWidget);
    expect(find.text('Resend in 1:00'), findsOneWidget);
    expect(field(tester).controller!.text, isEmpty);
    verify(() => auth.requestCode(email)).called(1);
  });

  testWidgets('offline, keeps the code and waits for a retry', (tester) async {
    when(() => auth.verifyCode(any(), any()))
        .thenThrow(const NetworkException());
    await pumpScreen(tester);

    await verifyCode(tester);

    expect(find.text('No connection'), findsOneWidget);
    expect(field(tester).enabled, isFalse);
    expect(field(tester).controller!.text, '482913');
    expect(buttonEnabled(tester), isFalse);

    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => true);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Almost there'), findsOneWidget);
  });

  testWidgets('shows a server error and still takes input', (tester) async {
    when(() => auth.verifyCode(any(), any()))
        .thenThrow(const ServerException());
    await pumpScreen(tester);

    await verifyCode(tester);

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(field(tester).enabled, isTrue);
    expect(buttonEnabled(tester), isTrue);
  });

  testWidgets('back returns to step 1', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Say hello'), findsOneWidget);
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
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);
    await pumpScreen(tester);
    // An expired code has the tallest notice.
    await tester.pump(const Duration(hours: 1, seconds: 1));

    await enter(tester, '482913');
    await tester.ensureVisible(find.text('Verify'));
    await tester.pump();
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('That code expired'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
