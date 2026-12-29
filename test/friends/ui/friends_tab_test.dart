import 'dart:async';

import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/home_screen.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/sync/sync_scope.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/friend_actions_scope.dart';
import 'package:chat_app/friends/ui/friends_tab.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';
import '../../helpers/mock_messages_repository.dart';

void main() {
  const dana = FriendUser(id: '1', username: 'dana_k', displayName: 'Dana Kim');
  const sam = FriendUser(id: '2', username: 'sam_o', displayName: 'Sam Ortiz');
  const lee = FriendUser(id: '3', username: 'lee_w', displayName: 'Lee Wong');

  late MockFriendsRepository friends;
  late ConnectivityRepository connectivity;

  tearDown(() => connectivity.dispose());

  setUp(() {
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    friends = MockFriendsRepository();
    when(friends.refresh).thenAnswer((_) async {});
  });

  /// With [settle] false, only the first frame is drawn.
  Future<void> pumpTab(
    WidgetTester tester,
    Stream<FriendLists?> lists, {
    bool settle = true,
    Widget Function(bool showsFriends)? home,
    Widget screen = const FriendActionsScope(
      child: Scaffold(body: FriendsTab()),
    ),
  }) async {
    when(friends.watchLists).thenAnswer((_) => lists);
    final router = GoRouter(
      initialLocation: home == null ? '/' : AppRoutes.home,
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        if (home != null)
          GoRoute(
            path: AppRoutes.home,
            builder: (_, state) => home(
              state.uri.queryParameters[AppRoutes.tabParameter] ==
                  AppRoutes.friendsTab,
            ),
          ),
        GoRoute(
          path: AppRoutes.addFriend,
          builder: (_, _) => const Text('add friend screen'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(value: connectivity),
          RepositoryProvider<FriendsRepository>.value(value: friends),
          RepositoryProvider<MessagesRepository>(
            create: (_) => MockMessagesRepository(),
          ),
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
    if (settle) await tester.pump();
  }

  testWidgets('shows a spinner while the first load runs', (tester) async {
    await pumpTab(tester, Stream.value(null));

    expect(find.byType(LoadingView), findsOneWidget);
  });

  testWidgets('lists the three sections in order', (tester) async {
    await pumpTab(
      tester,
      Stream.value(
        const FriendLists(incoming: [sam], outgoing: [lee], friends: [dana]),
      ),
    );

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Incoming requests'), lessThan(top('Sam Ortiz')));
    expect(top('Sam Ortiz'), lessThan(top('Outgoing requests')));
    expect(top('Outgoing requests'), lessThan(top('Lee Wong')));
    expect(top('Lee Wong'), lessThan(top('Friends')));
    expect(top('Friends'), lessThan(top('Dana Kim')));
    expect(find.text('@dana_k'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Add friend'), findsNothing);
  });

  testWidgets('hides empty request sections', (tester) async {
    await pumpTab(tester, Stream.value(const FriendLists(friends: [dana])));

    expect(find.text('Incoming requests'), findsNothing);
    expect(find.text('Outgoing requests'), findsNothing);
    expect(find.text('Friends'), findsOneWidget);
  });

  testWidgets('offers Add friend in an empty Friends section', (tester) async {
    await pumpTab(tester, Stream.value(const FriendLists(incoming: [sam])));
    expect(find.text('No friends yet.'), findsOneWidget);

    await tester.tap(find.text('Add friend'));
    await tester.pumpAndSettle();

    expect(find.text('add friend screen'), findsOneWidget);
  });

  testWidgets('shows the empty state with nothing at all', (tester) async {
    await pumpTab(tester, Stream.value(const FriendLists()));
    expect(find.text('No friends yet'), findsOneWidget);
    expect(find.text('Find people by their exact username.'), findsOneWidget);

    await tester.tap(find.text('Add friend'));
    await tester.pumpAndSettle();

    expect(find.text('add friend screen'), findsOneWidget);
  });

  testWidgets('draws no spinner before cached lists arrive', (tester) async {
    await pumpTab(
      tester,
      Stream.value(const FriendLists(friends: [dana])),
      settle: false,
    );
    expect(find.byType(LoadingView), findsNothing);

    await tester.pump();

    expect(find.text('Dana Kim'), findsOneWidget);
  });

  testWidgets('shows cached lists offline with no spinner', (tester) async {
    when(friends.refresh)
        .thenAnswer((_) async => throw const NetworkException());

    await pumpTab(tester, Stream.value(const FriendLists(friends: [dana])));
    await tester.pump();

    expect(find.text('Dana Kim'), findsOneWidget);
    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('offers Try again when the first load fails', (tester) async {
    final lists = StreamController<FriendLists?>();
    addTearDown(lists.close);
    when(friends.refresh)
        .thenAnswer((_) async => throw const NetworkException());
    await pumpTab(tester, lists.stream);
    lists.add(null);
    await tester.pumpAndSettle();

    when(friends.refresh)
        .thenAnswer((_) async => lists.add(const FriendLists(friends: [dana])));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Dana Kim'), findsOneWidget);
  });

  testWidgets('long names and large text do not overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const long = FriendUser(
      id: '4',
      username: 'a_very_long_username_indeed',
      displayName: 'Maximiliana Konstantinopolitanskaya-Featherstonehaugh',
    );

    await pumpTab(
      tester,
      Stream.value(const FriendLists(outgoing: [long], friends: [long])),
    );

    expect(tester.takeException(), isNull);
  });

  group('actions', () {
    const lists = FriendLists(incoming: [sam], outgoing: [lee]);

    void perform(FriendAction action, FriendUser user, [FriendRelation? to]) =>
        when(() => friends.perform(action, user)).thenAnswer((_) async => to);

    AppButton button(WidgetTester tester, String label) =>
        tester.widget<AppButton>(find.widgetWithText(AppButton, label));

    for (final (label, action, user) in [
      ('Accept', FriendAction.accept, sam),
      ('Decline', FriendAction.decline, sam),
      ('Cancel', FriendAction.cancel, lee),
    ]) {
      testWidgets('"$label" ${action.name}s the request', (tester) async {
        perform(action, user, FriendRelation.none);
        await pumpTab(tester, Stream.value(lists));

        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        verify(() => friends.perform(action, user)).called(1);
      });
    }

    testWidgets("a row in progress can't be tapped again", (tester) async {
      final gate = Completer<FriendRelation?>();
      when(() => friends.perform(FriendAction.accept, sam))
          .thenAnswer((_) => gate.future);
      await pumpTab(tester, Stream.value(lists));

      await tester.tap(find.text('Accept'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(button(tester, 'Decline').onPressed, isNull);
      expect(
        tester
            .widget<TextLink>(find.widgetWithText(TextLink, 'Cancel'))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byType(CircularProgressIndicator));
      verify(() => friends.perform(FriendAction.accept, sam)).called(1);
      gate.complete(FriendRelation.friends);
      await tester.pumpAndSettle();
    });

    testWidgets('a cancel in progress shows a spinner', (tester) async {
      final gate = Completer<FriendRelation?>();
      when(() => friends.perform(FriendAction.cancel, lee))
          .thenAnswer((_) => gate.future);
      await pumpTab(tester, Stream.value(lists));

      await tester.tap(find.text('Cancel'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      gate.complete(FriendRelation.none);
      await tester.pumpAndSettle();
    });

    testWidgets('a failed action shows a notice that retries', (tester) async {
      when(() => friends.perform(FriendAction.accept, sam))
          .thenAnswer((_) async => throw const ServerException());
      await pumpTab(tester, Stream.value(lists));

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong'), findsOneWidget);
      perform(FriendAction.accept, sam, FriendRelation.friends);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      verify(() => friends.perform(FriendAction.accept, sam)).called(2);
    });

    testWidgets('a gone request says so, then the notice leaves', (
      tester,
    ) async {
      perform(FriendAction.accept, sam);
      await pumpTab(tester, Stream.value(lists));

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.text('Request no longer exists'), findsOneWidget);
      expect(find.text('The list is up to date now.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Request no longer exists'), findsNothing);
    });

    group('across a switch to Chats', () {
      Future<void> openTab(WidgetTester tester, String label) async {
        await tester.tap(find.widgetWithText(NavigationDestination, label));
        // The frame of the switch, then the one with the cached lists.
        await tester.pump();
        await tester.pump();
      }

      Future<void> pumpFriends(WidgetTester tester) async {
        await pumpTab(
          tester,
          // The tab listens again each time it is opened.
          Stream.multi((controller) => controller.add(lists)),
          home: (showsFriends) => SyncScope(
            create: (_) =>
                SyncCubit(steps: const [], connectivity: connectivity),
            child: FriendActionsScope(
              child: HomeScreen(
                showsFriends: showsFriends,
                friendsTab: const FriendsTab(),
                friendsIcon: const Icon(Icons.group_outlined),
              ),
            ),
          ),
        );
        await openTab(tester, 'Friends');
      }

      testWidgets('a running action stays busy', (tester) async {
        final gate = Completer<FriendRelation?>();
        when(() => friends.perform(FriendAction.accept, sam))
            .thenAnswer((_) => gate.future);
        await pumpFriends(tester);
        await tester.tap(find.text('Accept'));
        await tester.pump();

        await openTab(tester, 'Chats');
        await openTab(tester, 'Friends');

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.byType(CircularProgressIndicator));
        verify(() => friends.perform(FriendAction.accept, sam)).called(1);
        gate.complete(FriendRelation.friends);
        await tester.pumpAndSettle();
      });

      testWidgets('a failure still shows its notice', (tester) async {
        final gate = Completer<FriendRelation?>();
        when(() => friends.perform(FriendAction.accept, sam))
            .thenAnswer((_) => gate.future);
        await pumpFriends(tester);
        await tester.tap(find.text('Accept'));
        await tester.pump();

        await openTab(tester, 'Chats');
        gate.completeError(const ServerException());
        await tester.pumpAndSettle();

        expect(find.text('Something went wrong'), findsOneWidget);
      });

      testWidgets('"Try again" still retries', (tester) async {
        when(() => friends.perform(FriendAction.accept, sam))
            .thenAnswer((_) async => throw const ServerException());
        await pumpFriends(tester);
        await tester.tap(find.text('Accept'));
        await tester.pumpAndSettle();

        await openTab(tester, 'Chats');
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        verify(() => friends.perform(FriendAction.accept, sam)).called(2);
      });
    });

    testWidgets('a gone request with a failed fetch claims nothing', (
      tester,
    ) async {
      perform(FriendAction.accept, sam);
      await pumpTab(tester, Stream.value(lists));
      when(friends.refresh)
          .thenAnswer((_) async => throw const ServerException());

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.text('Request no longer exists'), findsOneWidget);
      expect(find.text('The list is up to date now.'), findsNothing);
    });

    testWidgets('offline, actions are disabled', (tester) async {
      await pumpTab(tester, Stream.value(lists));

      connectivity.reportFailure(const NetworkException());
      await tester.pumpAndSettle();

      expect(button(tester, 'Accept').onPressed, isNull);
      expect(button(tester, 'Decline').onPressed, isNull);
      expect(
        tester
            .widget<TextLink>(find.widgetWithText(TextLink, 'Cancel'))
            .onPressed,
        isNull,
      );
      expect(find.text('Sam Ortiz'), findsOneWidget);
      connectivity.reportSuccess();
      await tester.pumpAndSettle();
      expect(button(tester, 'Accept').onPressed, isNotNull);
    });
  });

  // A request accepted between the two fetches is listed twice until the next.
  for (final (section, both) in const [
    ('incoming', FriendLists(incoming: [sam], friends: [dana, sam])),
    ('outgoing', FriendLists(outgoing: [sam], friends: [dana, sam])),
  ]) {
    testWidgets('a user also in $section requests can leave them', (
      tester,
    ) async {
      final cache = StreamController<FriendLists?>();
      addTearDown(cache.close);
      cache.add(both);
      await pumpTab(tester, cache.stream);

      cache.add(const FriendLists(friends: [dana, sam]));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Dana Kim'), findsOneWidget);
      expect(find.text('Sam Ortiz'), findsOneWidget);
    });
  }

  group('unfriend', () {
    const lists = FriendLists(incoming: [sam], friends: [dana]);
    const offlineText = "No connection. Try again once you're back online.";

    late StreamController<FriendLists?> cache;

    setUp(() => cache = StreamController<FriendLists?>());

    Future<void> openDialog(WidgetTester tester) async {
      cache.add(lists);
      await pumpTab(tester, cache.stream);
      await tester.longPress(find.text('Dana Kim'));
      await tester.pumpAndSettle();
    }

    Finder dialogButton(String label) =>
        find.widgetWithText(FilledButton, label);

    VoidCallback? onPressed(WidgetTester tester, Finder button) =>
        tester.widget<ButtonStyleButton>(button).onPressed;

    final cancel = find.widgetWithText(TextButton, 'Cancel');

    testWidgets('long-pressing a friend asks first', (tester) async {
      await openDialog(tester);

      expect(find.text('Unfriend Dana Kim?'), findsOneWidget);
      expect(
        find.text(
          "You won't be able to message each other. Your chat history stays.",
        ),
        findsOneWidget,
      );
      verifyNever(() => friends.unfriend(dana));
    });

    testWidgets('long-pressing a request does nothing', (tester) async {
      cache.add(lists);
      await pumpTab(tester, cache.stream);

      await tester.longPress(find.text('Sam Ortiz'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Cancel leaves the friendship', (tester) async {
      await openDialog(tester);

      await tester.tap(cancel);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Dana Kim'), findsOneWidget);
      verifyNever(() => friends.unfriend(dana));
    });

    testWidgets('confirming stays busy, then closes', (tester) async {
      final answer = Completer<void>();
      when(() => friends.unfriend(dana)).thenAnswer((_) => answer.future);
      await openDialog(tester);

      await tester.tap(dialogButton('Unfriend'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(onPressed(tester, find.byType(FilledButton).last), isNull);
      expect(onPressed(tester, cancel), isNull);
      // Neither the scrim nor back closes it while the request runs.
      await tester.tapAt(const Offset(5, 5));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsOneWidget);

      cache.add(const FriendLists(incoming: [sam]));
      answer.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Dana Kim'), findsNothing);
      expect(find.text('No friends yet.'), findsOneWidget);
      expect(find.textContaining('unfriended'), findsNothing);
      verify(() => friends.unfriend(dana)).called(1);
    });

    testWidgets('an error shows in the dialog and retries', (tester) async {
      var calls = 0;
      when(() => friends.unfriend(dana)).thenAnswer((_) async {
        if (++calls == 1) throw const ServerException();
      });
      await openDialog(tester);

      await tester.tap(dialogButton('Unfriend'));
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
      expect(find.text('Dana Kim'), findsOneWidget);

      await tester.tap(dialogButton('Try again'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('offline, it can only be cancelled', (tester) async {
      await openDialog(tester);

      connectivity.reportFailure(const NetworkException());
      await tester.pumpAndSettle();

      expect(find.text(offlineText), findsOneWidget);
      expect(onPressed(tester, dialogButton('Unfriend')), isNull);
      expect(onPressed(tester, cancel), isNotNull);

      connectivity.reportSuccess();
      await tester.pumpAndSettle();

      expect(find.text(offlineText), findsNothing);
      expect(onPressed(tester, dialogButton('Unfriend')), isNotNull);
    });

    testWidgets('a request lost to the network shows offline', (tester) async {
      when(() => friends.unfriend(dana)).thenAnswer((_) async {
        connectivity.reportFailure(const NetworkException());
        throw const NetworkException();
      });
      await openDialog(tester);

      await tester.tap(dialogButton('Unfriend'));
      await tester.pumpAndSettle();

      expect(find.text(offlineText), findsOneWidget);
      expect(onPressed(tester, dialogButton('Unfriend')), isNull);

      // Back online, the old failure is forgotten.
      connectivity.reportSuccess();
      await tester.pumpAndSettle();

      expect(find.text(offlineText), findsNothing);
      expect(onPressed(tester, dialogButton('Unfriend')), isNotNull);
    });

    testWidgets('a network failure while online offers Try again', (
      tester,
    ) async {
      when(() => friends.unfriend(dana))
          .thenAnswer((_) async => throw const NetworkException());
      await openDialog(tester);

      await tester.tap(dialogButton('Unfriend'));
      await tester.pumpAndSettle();

      expect(find.text(offlineText), findsOneWidget);
      expect(onPressed(tester, dialogButton('Try again')), isNotNull);
    });

    testWidgets('a friend row announces the tap and the long press', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpTab(tester, Stream.value(lists));

      expect(
        tester.getSemantics(find.text('Dana Kim')),
        matchesSemantics(
          label: 'Dana Kim\n@dana_k',
          hasTapAction: true,
          hasLongPressAction: true,
          onLongPressHint: 'Unfriend',
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });
  });
}
