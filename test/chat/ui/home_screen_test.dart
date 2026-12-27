import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';
import '../../helpers/mock_friends_repository.dart';

void main() {
  Future<void> pumpHome(WidgetTester tester) async {
    final auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(auth.watchProfile).thenAnswer(
      (_) => Stream.value(
        const Profile(username: 'maya_p', displayName: 'Maya Patel'),
      ),
    );
    when(auth.refreshProfile).thenAnswer((_) async {});
    final friends = MockFriendsRepository();
    when(friends.watchLists).thenAnswer(
      (_) => Stream.value(
        const FriendLists(
          friends: [
            FriendUser(id: 'id-1', username: 'dana_k', displayName: 'Dana Kim'),
          ],
        ),
      ),
    );
    when(friends.refresh).thenAnswer((_) async {});
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    addTearDown(connectivity.dispose);
    final router = createRouter(auth: auth, initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AuthRepository>.value(value: auth),
          RepositoryProvider.value(value: connectivity),
          RepositoryProvider<FriendsRepository>.value(value: friends),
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
  }

  Finder title(String text) => find.widgetWithText(AppBar, text);

  testWidgets('switches between the Chats and Friends tabs', (tester) async {
    await pumpHome(tester);
    expect(title('Chats'), findsOneWidget);

    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    expect(title('Friends'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.text('Dana Kim'), findsOneWidget);
  });

  testWidgets('opens Settings from Chats and comes back', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(title('Settings'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(title('Chats'), findsOneWidget);
  });

  testWidgets('opens Add friend from Friends and comes back', (tester) async {
    await pumpHome(tester);
    expect(find.byTooltip('Add friend'), findsNothing);
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add friend'));
    await tester.pumpAndSettle();
    expect(title('Add friend'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(title('Friends'), findsOneWidget);
  });
}
