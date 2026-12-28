import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/auth/ui/settings_screen.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';
import '../../helpers/mock_messages_repository.dart';

void main() {
  const offline =
      "No connection. If you log out anyway, this phone's data is removed.";
  const unexpected =
      'Something went wrong. If you log out anyway, '
      "this phone's data is removed.";

  late MockAuthRepository auth;
  late MockMessagesRepository messages;
  late ConnectivityRepository connectivity;

  setUp(() {
    auth = MockAuthRepository();
    messages = MockMessagesRepository();
    when(messages.unsentCount).thenAnswer((_) async => 0);
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(auth.watchProfile).thenAnswer(
      (_) => Stream.value(
        const Profile(username: 'maya_p', displayName: 'Maya Patel'),
      ),
    );
    when(auth.refreshProfile).thenAnswer((_) async {});
    when(auth.logOut).thenAnswer((_) async {});
    when(auth.logOutAnyway).thenAnswer((_) async {});
  });

  tearDown(() => connectivity.dispose());

  /// Settings, pushed over a stand-in for the screen it opens from.
  Future<void> pumpSettings(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('behind')),
        GoRoute(
          path: AppRoutes.settings,
          builder: (_, _) => const SettingsScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Text('login screen'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: auth),
          RepositoryProvider<MessagesRepository>.value(value: messages),
          RepositoryProvider.value(value: connectivity),
        ],
        child: BlocProvider(
          create: (_) => ConnectivityCubit(connectivity),
          child: MaterialApp.router(
            theme: AppTheme.dark(),
            routerConfig: router,
          ),
        ),
      ),
    );
    unawaited(router.push<void>(AppRoutes.settings));
    await tester.pumpAndSettle();
    // Disposes the cubits, and with them any retry timer.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
  }

  final logOut = find.widgetWithText(OutlinedButton, 'Log out');
  final anyway = find.widgetWithText(FilledButton, 'Log out anyway');
  final cancel = find.widgetWithText(TextButton, 'Cancel');

  testWidgets('logs out and shows Login', (tester) async {
    await pumpSettings(tester);

    await tester.tap(logOut);
    await tester.pumpAndSettle();

    verify(auth.logOut).called(1);
    verifyNever(auth.logOutAnyway);
    expect(find.text('login screen'), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets('shows progress and blocks leaving meanwhile', (tester) async {
    final done = Completer<void>();
    when(auth.logOut).thenAnswer((_) => done.future);
    await pumpSettings(tester);

    await tester.tap(logOut);
    await tester.pump();

    expect(find.bySemanticsLabel('Logging out'), findsOneWidget);
    // The stroke stays inside the 22 dp the design gives it.
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.descendant(
              of: find.byType(OutlinedButton),
              matching: find.byType(CircularProgressIndicator),
            ),
          )
          .strokeAlign,
      CircularProgressIndicator.strokeAlignInside,
    );
    expect(logOut, findsNothing);
    await tester.tap(find.byType(OutlinedButton));
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SettingsScreen), findsOneWidget);
    verify(auth.logOut).called(1);

    done.complete();
    await tester.pumpAndSettle();
    expect(find.text('login screen'), findsOneWidget);
  });

  for (final (name, error, message) in const [
    ('offline', NetworkException(), offline),
    ('failed', ServerException(), unexpected),
  ]) {
    testWidgets('$name: offers to log out anyway', (tester) async {
      when(auth.logOut).thenThrow(error);
      await pumpSettings(tester);

      await tester.tap(logOut);
      await tester.pumpAndSettle();

      expect(find.text("Couldn't log out"), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      verifyNever(auth.logOutAnyway);

      await tester.tap(anyway);
      await tester.pumpAndSettle();

      verify(auth.logOutAnyway).called(1);
      expect(find.text('login screen'), findsOneWidget);
    });
  }

  testWidgets('cancelling stays logged in and allows another try', (
    tester,
  ) async {
    when(auth.logOut).thenThrow(const NetworkException());
    await pumpSettings(tester);

    await tester.tap(logOut);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SettingsScreen), findsOneWidget);
    verifyNever(auth.logOutAnyway);
    await tester.tap(logOut);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('dismissing the dialog is cancelling', (tester) async {
    when(auth.logOut).thenThrow(const NetworkException());
    await pumpSettings(tester);

    await tester.tap(logOut);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(logOut, findsOneWidget);
    verifyNever(auth.logOutAnyway);
  });

  testWidgets('once signed out, the only way on is to try again', (
    tester,
  ) async {
    when(auth.logOut).thenAnswer((_) async {
      when(() => auth.signedInEmail).thenReturn(null);
      throw StateError('disk');
    });
    await pumpSettings(tester);

    await tester.tap(logOut);
    await tester.pumpAndSettle();
    expect(cancel, findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(anyway);
    await tester.pumpAndSettle();

    verify(auth.logOutAnyway).called(1);
    expect(find.text('login screen'), findsOneWidget);
  });

  testWidgets('the confirm button is dark text on the error colour', (
    tester,
  ) async {
    when(auth.logOut).thenThrow(const NetworkException());
    await pumpSettings(tester);
    await tester.tap(logOut);
    await tester.pumpAndSettle();

    final scheme = AppTheme.dark().colorScheme;
    final style = tester.widget<FilledButton>(anyway).style!;
    expect(style.backgroundColor!.resolve({}), scheme.error);
    expect(style.foregroundColor!.resolve({}), scheme.onPrimary);
  });

  testWidgets('is there when the profile failed to load', (tester) async {
    when(auth.watchProfile).thenAnswer((_) => Stream.value(null));
    when(auth.refreshProfile).thenThrow(const ServerException());

    await pumpSettings(tester);

    expect(logOut, findsOneWidget);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    when(auth.logOut).thenThrow(const ServerException());

    await pumpSettings(tester);
    await tester.tap(logOut);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(anyway, findsOneWidget);
  });

  group('with unsent messages', () {
    final confirm = find.widgetWithText(FilledButton, 'Log out');

    testWidgets('shows the count before logging out', (tester) async {
      when(messages.unsentCount).thenAnswer((_) async => 2);
      await pumpSettings(tester);

      await tester.tap(logOut);
      await tester.pumpAndSettle();

      expect(find.text('Log out?'), findsOneWidget);
      expect(
        find.text(
          "2 messages won't be sent. Logging out removes them from this "
          'phone.',
        ),
        findsOneWidget,
      );
      verifyNever(auth.logOut);

      await tester.tap(confirm);
      await tester.pumpAndSettle();

      verify(auth.logOut).called(1);
      expect(find.text('login screen'), findsOneWidget);
    });

    testWidgets('can be cancelled', (tester) async {
      when(messages.unsentCount).thenAnswer((_) async => 1);
      await pumpSettings(tester);

      await tester.tap(logOut);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "1 message won't be sent. Logging out removes it from this phone.",
        ),
        findsOneWidget,
      );
      await tester.tap(cancel);
      await tester.pumpAndSettle();

      verifyNever(auth.logOut);
      verifyNever(auth.logOutAnyway);
      expect(tester.widget<OutlinedButton>(logOut).enabled, isTrue);
    });

    testWidgets('still offers Log out anyway when offline', (tester) async {
      when(messages.unsentCount).thenAnswer((_) async => 2);
      when(auth.logOut).thenThrow(const NetworkException());
      await pumpSettings(tester);

      await tester.tap(logOut);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      await tester.tap(anyway);
      await tester.pumpAndSettle();

      verify(auth.logOutAnyway).called(1);
      expect(find.text('login screen'), findsOneWidget);
    });
  });
}
