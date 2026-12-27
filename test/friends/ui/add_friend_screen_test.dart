import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/add_friend_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';

void main() {
  late MockFriendsRepository friends;
  late ConnectivityRepository connectivity;

  setUp(() {
    friends = MockFriendsRepository();
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
  });

  tearDown(() => connectivity.dispose());

  FoundUser dana(FriendRelation relation) => FoundUser(
    id: 'id-1',
    username: 'dana_k',
    displayName: 'Dana Kim',
    relation: relation,
  );

  void answer(FoundUser? user) =>
      when(() => friends.search(any())).thenAnswer((_) async => user);

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    RepositoryProvider<FriendsRepository>.value(
      value: friends,
      child: BlocProvider(
        create: (_) => ConnectivityCubit(connectivity),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const AddFriendScreen(),
        ),
      ),
    ),
  );

  Future<void> search(WidgetTester tester, String input) async {
    await tester.enterText(find.byType(TextField), input);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('starts idle with a focused field', (tester) async {
    await pump(tester);

    expect(find.text('Enter their exact username.'), findsOneWidget);
    expect(find.widgetWithText(AppButton, 'Search'), findsNothing);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('offers Search while typing', (tester) async {
    answer(null);
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'dana');
    await tester.pump();
    expect(find.text('Enter their exact username.'), findsNothing);
    await tester.tap(find.text('Search'));
    await tester.pump();

    verify(() => friends.search('dana')).called(1);
  });

  testWidgets('searches "@Alex" as "alex"', (tester) async {
    answer(null);
    await pump(tester);

    await search(tester, '@Alex');

    expect(fieldText(tester), 'alex');
    verify(() => friends.search('alex')).called(1);
  });

  testWidgets('shows an inline error for a bad format', (tester) async {
    await pump(tester);

    await search(tester, 'dana.k');

    expect(find.text('Use 3–20 characters: a–z, 0–9 or _'), findsOneWidget);
    expect(find.text('Search'), findsNothing);
    verifyNever(() => friends.search(any()));
  });

  testWidgets('shows a spinner while searching', (tester) async {
    final pending = Completer<FoundUser?>();
    when(() => friends.search(any())).thenAnswer((_) => pending.future);
    await pump(tester);

    await search(tester, 'dana_k');

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('says when no user was found', (tester) async {
    answer(null);
    await pump(tester);

    await search(tester, 'danny_k');

    expect(find.text('No user found'), findsOneWidget);
  });

  for (final (relation, note, actions) in const [
    (FriendRelation.none, null, ['Send request']),
    (FriendRelation.self, "That's you", <String>[]),
    (FriendRelation.friends, 'Already friends', <String>[]),
    (FriendRelation.outgoing, 'Pending', ['Cancel request']),
    (
      FriendRelation.incoming,
      'Sent you a friend request',
      ['Accept', 'Decline'],
    ),
  ]) {
    testWidgets('shows the ${relation.name} result', (tester) async {
      answer(dana(relation));
      await pump(tester);

      await search(tester, 'dana_k');

      expect(find.text('Dana Kim'), findsOneWidget);
      expect(find.text('@dana_k'), findsOneWidget);
      expect(find.text('DK'), findsOneWidget);
      if (note != null) expect(find.text(note), findsOneWidget);
      final buttons = tester.widgetList<AppButton>(find.byType(AppButton));
      expect(buttons.map((button) => button.label), actions);
      // Enabled look; S-18 wires them.
      expect(buttons.every((button) => button.onPressed != null), isTrue);
    });
  }

  for (final (error, title) in <(Exception, String)>[
    (const NetworkException(), 'No connection'),
    (const ServerException(), 'Something went wrong'),
  ]) {
    testWidgets('shows "$title" and tries again', (tester) async {
      when(() => friends.search(any())).thenThrow(error);
      await pump(tester);
      await search(tester, 'dana_k');
      expect(find.text(title), findsOneWidget);

      answer(null);
      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(find.text('No user found'), findsOneWidget);
      verify(() => friends.search('dana_k')).called(2);
    });
  }

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    answer(dana(FriendRelation.incoming));
    await pump(tester);

    await search(tester, 'dana_k');

    expect(tester.takeException(), isNull);
  });

  group('actions', () {
    const user = FriendUser(
      id: 'id-1',
      username: 'dana_k',
      displayName: 'Dana Kim',
    );

    Future<void> findDana(WidgetTester tester, FriendRelation relation) async {
      answer(dana(relation));
      await pump(tester);
      await search(tester, 'dana_k');
      await tester.pumpAndSettle();
    }

    void perform(FriendAction action, FriendRelation? relation) =>
        when(() => friends.perform(action, user))
            .thenAnswer((_) async => relation);

    void fail(FriendAction action, Exception error) =>
        when(() => friends.perform(action, user))
            .thenAnswer((_) async => throw error);

    for (final (relation, label, action, after, shown) in [
      (
        FriendRelation.none,
        'Send request',
        FriendAction.send,
        FriendRelation.outgoing,
        'Cancel request',
      ),
      (
        FriendRelation.none,
        'Send request',
        FriendAction.send,
        FriendRelation.friends,
        'Already friends',
      ),
      (
        FriendRelation.outgoing,
        'Cancel request',
        FriendAction.cancel,
        FriendRelation.none,
        'Send request',
      ),
      (
        FriendRelation.incoming,
        'Accept',
        FriendAction.accept,
        FriendRelation.friends,
        'Already friends',
      ),
      (
        FriendRelation.incoming,
        'Decline',
        FriendAction.decline,
        FriendRelation.none,
        'Send request',
      ),
    ]) {
      testWidgets('"$label" shows "$shown"', (tester) async {
        perform(action, after);
        await findDana(tester, relation);

        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        expect(find.text(shown), findsOneWidget);
      });
    }

    testWidgets("a send in progress can't be tapped again", (tester) async {
      final gate = Completer<FriendRelation?>();
      when(() => friends.perform(FriendAction.send, user))
          .thenAnswer((_) => gate.future);
      await findDana(tester, FriendRelation.none);

      await tester.tap(find.byType(AppButton));
      await tester.pump();
      await tester.tap(find.byType(AppButton));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      verify(() => friends.perform(FriendAction.send, user)).called(1);
      gate.complete(FriendRelation.outgoing);
      await tester.pumpAndSettle();
    });

    testWidgets('a failed send offers "Try again"', (tester) async {
      fail(FriendAction.send, const ServerException());
      await findDana(tester, FriendRelation.none);

      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong.'), findsOneWidget);
      perform(FriendAction.send, FriendRelation.outgoing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel request'), findsOneWidget);
      expect(find.text('Something went wrong.'), findsNothing);
    });

    testWidgets('a new search forgets an old send failure', (tester) async {
      fail(FriendAction.send, const ServerException());
      await findDana(tester, FriendRelation.none);
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();

      await search(tester, 'dana');
      await search(tester, 'dana_k');
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong.'), findsNothing);
      expect(find.text('Send request'), findsOneWidget);
    });

    testWidgets('a send that fails to connect while online says so', (
      tester,
    ) async {
      fail(FriendAction.send, const NetworkException());
      await findDana(tester, FriendRelation.none);

      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();

      expect(find.text('No connection'), findsOneWidget);
      perform(FriendAction.send, FriendRelation.outgoing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel request'), findsOneWidget);
    });

    testWidgets('a send that takes the app offline shows that once', (
      tester,
    ) async {
      when(() => friends.perform(FriendAction.send, user))
          .thenAnswer((_) async {
            connectivity.reportFailure(const NetworkException());
            throw const NetworkException();
          });
      await findDana(tester, FriendRelation.none);

      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();

      expect(find.text('No connection'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a failed cancel shows a notice that retries', (tester) async {
      fail(FriendAction.cancel, const ServerException());
      await findDana(tester, FriendRelation.outgoing);

      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong'), findsOneWidget);
      perform(FriendAction.cancel, FriendRelation.none);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Send request'), findsOneWidget);
    });

    testWidgets('a gone request says so and reloads the user', (tester) async {
      perform(FriendAction.accept, null);
      when(friends.refresh).thenAnswer((_) async {});
      await findDana(tester, FriendRelation.incoming);
      answer(dana(FriendRelation.none));

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.text('Request no longer exists'), findsOneWidget);
      expect(find.text('Send request'), findsOneWidget);
    });

    testWidgets('offline replaces the result, and retries the search', (
      tester,
    ) async {
      await findDana(tester, FriendRelation.none);

      connectivity.reportFailure(const NetworkException());
      await tester.pumpAndSettle();

      expect(find.text('No connection'), findsOneWidget);
      expect(find.text('Send request'), findsNothing);
      await tester.tap(find.text('Try again'));
      verify(() => friends.search('dana_k')).called(2);
    });
  });
}
