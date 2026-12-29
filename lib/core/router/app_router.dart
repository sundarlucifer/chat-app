import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/account_details_screen.dart';
import 'package:chat_app/auth/ui/forgot_password_screen.dart';
import 'package:chat_app/auth/ui/login_screen.dart';
import 'package:chat_app/auth/ui/reset_password_screen.dart';
import 'package:chat_app/auth/ui/settings_screen.dart';
import 'package:chat_app/auth/ui/sign_up_screen.dart';
import 'package:chat_app/auth/ui/splash_screen.dart';
import 'package:chat_app/auth/ui/verify_email_screen.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/chat_screen.dart';
import 'package:chat_app/chat/ui/home_screen.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/router/enclosing_route.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/sync/sync_scope.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/add_friend_screen.dart';
import 'package:chat_app/friends/ui/friend_actions_scope.dart';
import 'package:chat_app/friends/ui/friends_tab.dart';
import 'package:chat_app/friends/ui/friends_tab_icon.dart';
import 'package:chat_app/friends/ui/unfriend_dialog.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:chat_app/push/ui/notification_permission_ask.dart';
import 'package:chat_app/push/ui/notification_permission_screen.dart';
import 'package:chat_app/push/ui/notifications_off_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The routes that don't need a session. Every other one does.
const _signedOutRoutes = <String>{
  AppRoutes.splash,
  AppRoutes.signUp,
  AppRoutes.verifyEmail,
  AppRoutes.login,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
};

/// The catch-up, in order (PRD 3.4), and what sets it off.
SyncCubit _createSync(BuildContext context) {
  final friends = context.read<FriendsRepository>();
  final messages = context.read<MessagesRepository>();
  final connectivity = context.read<ConnectivityRepository>();
  final push = context.read<PushRepository>();
  return SyncCubit(
    connectivity: connectivity,
    // In the order of PRD 3.4: the queue goes out before anything comes in.
    // The push step only starts its work, so messaging never waits on FCM.
    steps: [
      messages.flush,
      friends.refresh,
      messages.refresh,
      push.registration(),
    ],
    triggers: [
      friends.watchRemoteChanges,
      messages.watchRemoteChanges,
      push.watchTokenRefresh,
      () => connectivity.networkRestored,
    ],
  );
}

GoRouter createRouter({
  required AuthRepository auth,
  String initialLocation = AppRoutes.splash,
}) => GoRouter(
  initialLocation: initialLocation,
  redirect: (context, state) =>
      !_signedOutRoutes.contains(state.matchedLocation) &&
          auth.signedInEmail == null
      ? AppRoutes.login
      : null,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    // Auth.
    GoRoute(
      path: AppRoutes.signUp,
      builder: (context, state) => const SignUpScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail,
      redirect: (context, state) =>
          state.uri.queryParameters[AppRoutes.emailParameter] == null
          ? AppRoutes.signUp
          : null,
      builder: (context, state) => VerifyEmailScreen(
        email: state.uri.queryParameters[AppRoutes.emailParameter]!,
      ),
    ),
    GoRoute(
      path: AppRoutes.accountDetails,
      builder: (context, state) => const AccountDetailsScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: AppRoutes.resetPassword,
      redirect: (context, state) =>
          state.uri.queryParameters[AppRoutes.emailParameter] == null
          ? AppRoutes.forgotPassword
          : null,
      builder: (context, state) => ResetPasswordScreen(
        email: state.uri.queryParameters[AppRoutes.emailParameter]!,
      ),
    ),
    // Signed in.
    // Share one catch-up, so that the banner also shows in a chat.
    ShellRoute(
      builder: (context, state, child) => EnclosingRoute(
        child: SyncScope(create: _createSync, child: child),
      ),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) {
            final showsFriends =
                state.uri.queryParameters[AppRoutes.tabParameter] ==
                AppRoutes.friendsTab;
            return FriendActionsScope(
              child: NotificationPermissionAsk(
                onChats: !showsFriends,
                child: HomeScreen(
                  showsFriends: showsFriends,
                  friendsTab: const FriendsTab(),
                  friendsIcon: const FriendsTabIcon(),
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.chat,
          builder: (context, state) => ChatScreen(
            peerId: state.pathParameters[AppRoutes.peerParameter]!,
            peerName: state.uri.queryParameters[AppRoutes.nameParameter],
            onUnfriend: showUnfriendDialog,
          ),
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (context, state) =>
          const SettingsScreen(notificationsRow: NotificationsOffRow()),
    ),
    GoRoute(
      path: AppRoutes.notificationPermission,
      builder: (context, state) => const NotificationPermissionScreen(),
    ),
    GoRoute(
      path: AppRoutes.addFriend,
      builder: (context, state) => const AddFriendScreen(),
    ),
  ],
);
