import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:go_router/go_router.dart';

/// Takes taps on notifications to their screens (Q28). A tap that starts the
/// app waits for the splash screen to check the session.
class NotificationTapRouter {
  new({
    required this._router,
    required this._auth,
    required Stream<NotificationTap> taps,
  }) {
    _router.routerDelegate.addListener(_routeLater);
    _taps = taps.listen((tap) {
      _pending = tap;
      _route();
    });
  }

  final GoRouter _router;
  final AuthRepository _auth;
  late final StreamSubscription<NotificationTap> _taps;

  /// The tap not yet acted on; a later one replaces it.
  NotificationTap? _pending;

  Future<void> dispose() {
    _router.routerDelegate.removeListener(_routeLater);
    _pending = null;
    return _taps.cancel();
  }

  /// Not from within the router's own notification, which must finish first.
  void _routeLater() {
    if (_pending != null) scheduleMicrotask(_route);
  }

  void _route() {
    final tap = _pending;
    if (tap == null || _router.routerDelegate.currentConfiguration.isEmpty) {
      return;
    }
    final path = _router.state.uri.path;
    if (path == AppRoutes.splash) return;
    _pending = null;

    if (_auth.signedInEmail == null) {
      _router.go(AppRoutes.login);
      return;
    }
    // Signup or a password reset is unfinished, or the notification was for
    // another account.
    if (AppRoutes.beforeHome.contains(path) ||
        tap.recipientId != _auth.signedInUserId) {
      return;
    }
    switch (tap) {
      case MessageTap(:final senderId, :final senderName):
        if (path == AppRoutes.chatFor(senderId)) return;
        _router.go(AppRoutes.home);
        unawaited(_router.push(AppRoutes.chatFor(senderId, name: senderName)));
      case FriendTap():
        _router.go(AppRoutes.homeFriends);
    }
  }
}
