import 'dart:async';

import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/friends_tab.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';

void main() {
  const dana = FriendUser(id: '1', username: 'dana_k', displayName: 'Dana Kim');
  const sam = FriendUser(id: '2', username: 'sam_o', displayName: 'Sam Ortiz');
  const lee = FriendUser(id: '3', username: 'lee_w', displayName: 'Lee Wong');

  late MockFriendsRepository friends;

  setUp(() {
    friends = MockFriendsRepository();
    when(friends.refresh).thenAnswer((_) async {});
  });

  /// With [settle] false, only the first frame is drawn.
  Future<void> pumpTab(
    WidgetTester tester,
    Stream<FriendLists?> lists, {
    bool settle = true,
  }) async {
    when(friends.watchLists).thenAnswer((_) => lists);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: FriendsTab()),
        ),
        GoRoute(
          path: AppRoutes.addFriend,
          builder: (_, _) => const Text('add friend screen'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<FriendsRepository>.value(
        value: friends,
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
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
}
