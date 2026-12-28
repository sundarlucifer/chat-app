import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/auth/ui/settings_screen.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';
import '../../helpers/mock_messages_repository.dart';

void main() {
  const maya = Profile(username: 'maya_p', displayName: 'Maya Patel');
  const offlineHelper = 'Connect to the internet to change your name.';

  late MockAuthRepository auth;
  late MockMessagesRepository messages;
  late ConnectivityRepository connectivity;
  late StreamController<Profile?> cache;

  setUp(() {
    auth = MockAuthRepository();
    messages = MockMessagesRepository();
    when(messages.unsentCount).thenAnswer((_) async => 0);
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    cache = StreamController<Profile?>();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(auth.watchProfile).thenAnswer((_) => cache.stream);
    when(auth.refreshProfile).thenAnswer((_) async {});
    when(() => auth.updateDisplayName(any())).thenAnswer((_) async {});
  });

  tearDown(() => connectivity.dispose());

  Future<void> pumpScreen(WidgetTester tester, {Profile? cached = maya}) async {
    if (cached != null) cache.add(cached);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: auth),
          RepositoryProvider<MessagesRepository>.value(value: messages),
          RepositoryProvider.value(value: connectivity),
        ],
        child: BlocProvider(
          create: (_) => ConnectivityCubit(connectivity),
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    // Disposes the cubit, and with it the retry timer.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
  }

  final name = find.widgetWithText(TextField, 'Display name');
  final save = find.widgetWithText(TextButton, 'Save');

  TextField field(WidgetTester tester) => tester.widget(name);

  String typed(WidgetTester tester) => field(tester).controller!.text;

  testWidgets('shows the profile, the email and the version', (tester) async {
    await pumpScreen(tester);

    expect(typed(tester), 'Maya Patel');
    expect(find.text('@maya_p'), findsOneWidget);
    expect(find.text('maya@example.com'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(save, findsNothing);
    // The display name is the only thing that takes input.
    expect(find.byType(EditableText), findsOneWidget);
  });

  testWidgets('saves an edited name', (tester) async {
    final done = Completer<void>();
    when(() => auth.updateDisplayName(any())).thenAnswer((_) => done.future);
    await pumpScreen(tester);

    await tester.enterText(name, ' Maya P. ');
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    expect(find.bySemanticsLabel('Saving'), findsOneWidget);
    expect(field(tester).readOnly, isTrue);

    done.complete();
    await tester.pumpAndSettle();

    verify(() => auth.updateDisplayName('Maya P.')).called(1);
    expect(typed(tester), 'Maya P.');
    expect(save, findsNothing);
  });

  testWidgets('the keyboard action saves too', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(name, 'Maya P.');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    verify(() => auth.updateDisplayName('Maya P.')).called(1);
  });

  testWidgets('validates as the name is typed', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(name, '  ');
    await tester.pump();

    expect(find.text('Enter 1–30 characters.'), findsOneWidget);
    expect(tester.widget<TextButton>(save).onPressed, isNull);

    await tester.enterText(name, 'M');
    await tester.pump();

    expect(find.text('Enter 1–30 characters.'), findsNothing);
    expect(tester.widget<TextButton>(save).onPressed, isNotNull);
  });

  testWidgets('a failed save keeps the typed name', (tester) async {
    when(() => auth.updateDisplayName(any()))
        .thenThrow(const ServerException());
    await pumpScreen(tester);

    await tester.enterText(name, 'Maya P.');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    // The name is not at fault, so the field is not in the error state.
    final decoration = field(tester).decoration!;
    expect(decoration.errorText, isNull);
    expect(decoration.helperStyle!.color, AppTheme.dark().colorScheme.error);
    expect(typed(tester), 'Maya P.');
    expect(tester.widget<TextButton>(save).onPressed, isNotNull);
  });

  testWidgets('offline shows the cached name and disables saving', (
    tester,
  ) async {
    connectivity.reportFailure(const NetworkException());
    await pumpScreen(tester);

    expect(typed(tester), 'Maya Patel');
    expect(field(tester).enabled, isFalse);
    expect(find.text(offlineHelper), findsOneWidget);
    expect(save, findsNothing);
  });

  testWidgets('a save that finds no connection keeps the typed name', (
    tester,
  ) async {
    when(() => auth.updateDisplayName(any())).thenAnswer((_) async {
      connectivity.reportFailure(const NetworkException());
      throw const NetworkException();
    });
    await pumpScreen(tester);

    await tester.enterText(name, 'Maya P.');
    await tester.pump();
    await tester.tap(save);
    await tester.pump();
    await tester.pump();

    expect(find.text(offlineHelper), findsOneWidget);
    expect(typed(tester), 'Maya P.');
    expect(save, findsNothing);

    connectivity.reportSuccess();
    await tester.pump();
    await tester.pump();

    expect(find.text(offlineHelper), findsNothing);
    expect(typed(tester), 'Maya P.');
    expect(tester.widget<TextButton>(save).onPressed, isNotNull);
  });

  testWidgets('a newer cached name replaces an untouched one only', (
    tester,
  ) async {
    await pumpScreen(tester);

    cache.add(const Profile(username: 'maya_p', displayName: 'Maya'));
    await tester.pumpAndSettle();
    expect(typed(tester), 'Maya');

    await tester.enterText(name, 'Typing');
    cache.add(maya);
    await tester.pumpAndSettle();
    expect(typed(tester), 'Typing');
  });

  testWidgets('with nothing cached, loads and then offers a retry', (
    tester,
  ) async {
    final fetch = Completer<void>();
    when(auth.refreshProfile).thenAnswer((_) => fetch.future);
    await pumpScreen(tester, cached: null);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);

    fetch.completeError(const ServerException());
    await tester.pump();
    await tester.pump();
    expect(find.text('Something went wrong'), findsOneWidget);

    when(auth.refreshProfile).thenAnswer((_) async => cache.add(maya));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(typed(tester), 'Maya Patel');
  });

  testWidgets('does not overflow with large text and the keyboard open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpScreen(tester);

    expect(tester.takeException(), isNull);
  });
}
