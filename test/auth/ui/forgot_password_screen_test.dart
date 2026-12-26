import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const email = 'maya@example.com';
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.requestResetCode(any())).thenAnswer((_) async {});
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    final router = createRouter(
      auth: auth,
      initialLocation: AppRoutes.forgotPassword,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<AuthRepository>.value(
        value: auth,
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
  }

  Future<void> send(WidgetTester tester, String address) async {
    await tester.enterText(find.byType(TextField), address);
    await tester.pump();
    await tester.tap(find.text('Send code'));
    await tester.pump();
  }

  bool buttonEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  testWidgets('starts in the email field with a disabled button', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(tester.widget<TextField>(find.byType(TextField)).autofocus, isTrue);

    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(buttonEnabled(tester), isFalse);
  });

  testWidgets('leads to the code and new password', (tester) async {
    await pumpScreen(tester);

    await send(tester, email);
    await tester.pumpAndSettle();

    expect(find.text('Save password'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
  });

  testWidgets('can come back from the code and send again', (tester) async {
    await pumpScreen(tester);
    await send(tester, email);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    expect(find.text('Save password'), findsOneWidget);
    verify(() => auth.requestResetCode(email)).called(2);
  });

  testWidgets('flags a malformed email', (tester) async {
    await pumpScreen(tester);

    await send(tester, 'maya@');

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    verifyNever(() => auth.requestResetCode(any()));
  });

  testWidgets('shows that a code is being sent', (tester) async {
    final request = Completer<void>();
    when(() => auth.requestResetCode(any())).thenAnswer((_) => request.future);
    await pumpScreen(tester);

    await send(tester, email);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    request.complete();
  });

  testWidgets('offline disables the form and can be retried', (tester) async {
    when(() => auth.requestResetCode(any()))
        .thenThrow(const NetworkException());
    await pumpScreen(tester);

    await send(tester, email);

    expect(find.text('No connection'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(buttonEnabled(tester), isFalse);

    when(() => auth.requestResetCode(any())).thenAnswer((_) async {});
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Save password'), findsOneWidget);
  });

  testWidgets('shows a server error', (tester) async {
    when(() => auth.requestResetCode(any())).thenThrow(const ServerException());
    await pumpScreen(tester);

    await send(tester, email);

    expect(find.textContaining('Something went wrong'), findsOneWidget);
    expect(buttonEnabled(tester), isTrue);
  });
}
