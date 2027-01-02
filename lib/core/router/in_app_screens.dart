import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:go_router/go_router.dart';

/// Whether the screen on show in [router] takes an in-app notification of
/// [push] (PRD 3.5). Dialogs and menus don't change that screen.
bool screenShows(GoRouter router, IncomingPush push) {
  if (router.routerDelegate.currentConfiguration.isEmpty) return false;
  final uri = router.state.uri;
  final path = uri.path;
  if (AppRoutes.beforeHome.contains(path) ||
      path == AppRoutes.notificationPermission) {
    return false;
  }
  final onHome = path == AppRoutes.home;
  final onFriends =
      onHome &&
      uri.queryParameters[AppRoutes.tabParameter] == AppRoutes.friendsTab;
  // The screens that show the news themselves.
  return switch (push.type) {
    PushType.message =>
      !(onHome && !onFriends) && path != AppRoutes.chatFor(push.senderId),
    PushType.friendRequest || PushType.friendAccepted => !onFriends,
  };
}
