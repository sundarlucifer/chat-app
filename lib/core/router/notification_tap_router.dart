import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:flutter/widgets.dart';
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
    _taps = taps.listen(open);
  }

  final GoRouter _router;
  final AuthRepository _auth;
  late final StreamSubscription<NotificationTap> _taps;

  /// The tap not yet acted on; a later one replaces it.
  NotificationTap? _pending;

  /// Takes [tap] to its screen, as soon as there is one to leave.
  void open(NotificationTap tap) {
    _pending = tap;
    _route();
  }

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
    if (_screenIsBusy) return;

    if (_auth.signedInEmail == null) {
      // A logout that failed after signing out still has to wipe, and goes to
      // Login itself.
      if (path == AppRoutes.settings) return;
      _router.go(AppRoutes.login);
      return;
    }
    // Signup or a password reset is unfinished, or the notification was for
    // another account.
    if (AppRoutes.beforeHome.contains(path) ||
        tap.recipientId != _auth.signedInUserId) {
      return;
    }
    _closeOverlays();
    switch (tap) {
      case MessageTap(:final senderId, :final senderName):
        if (path == AppRoutes.chatFor(senderId)) return;
        _router.go(AppRoutes.home);
        unawaited(_router.push(AppRoutes.chatFor(senderId, name: senderName)));
      case FriendTap():
        _router.go(AppRoutes.homeFriends);
    }
  }

  /// Closes the dialogs and menus, which routing leaves over its destination.
  /// An unfriend request under way goes on without its dialog.
  /// Whether the screen on show blocks back while a request of its own runs, as
  /// Settings does while logging out. Leaving it would drop the result.
  bool get _screenIsBusy {
    final delegate = _router.routerDelegate;
    // The shell's page also blocks back, whenever a chat is stacked in it.
    if (delegate.currentConfiguration.matches.last is ShellRouteMatch) {
      return false;
    }
    Route<Object?>? top;
    // Only reads the top route, as nothing is popped.
    delegate.navigatorKey.currentState?.popUntil((route) {
      top = route;
      return true;
    });
    // A dialog is not a screen: a tap closes it.
    final route = top;
    return route is ModalRoute &&
        route.settings is Page &&
        route.popDisposition == RoutePopDisposition.doNotPop;
  }

  void _closeOverlays() {
    final delegate = _router.routerDelegate;
    final navigators = [
      delegate.navigatorKey,
      for (final match in delegate.currentConfiguration.matches)
        if (match is ShellRouteMatch) match.navigatorKey,
    ];
    for (final navigator in navigators) {
      // Not `maybePop`: a tap also closes what can't be dismissed by hand.
      navigator.currentState?.popUntil((route) => route.settings is Page);
    }
  }
}
