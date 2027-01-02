import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/in_app_screens.dart';
import 'package:chat_app/core/router/notification_tap_router.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/bloc/in_app_notification_cubit.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:chat_app/push/ui/in_app_notification_host.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ChatApp extends StatefulWidget {
  const new({
    required this.config,
    required this.database,
    required this.connectivity,
    required this.auth,
    required this.friends,
    required this.messages,
    required this.push,
    required this.notifications,
    super.key,
  });

  final AppConfig config;
  final AppDatabase database;
  final ConnectivityRepository connectivity;
  final AuthRepository auth;
  final FriendsRepository friends;
  final MessagesRepository messages;
  final PushRepository push;
  final NotificationRepository notifications;

  @override
  State<ChatApp> createState() => _ChatAppState();
}

class _ChatAppState extends State<ChatApp> {
  late final GoRouter _router = createRouter(auth: widget.auth);
  late final StreamSubscription<void> _sessionExpired;
  late final NotificationTapRouter _taps;
  late final InAppNotificationCubit _inApp;

  @override
  void initState() {
    super.initState();
    // Re-runs the router's redirect, which leaves signed-in screens.
    _sessionExpired = widget.auth.sessionExpired.listen(
      (_) => _router.refresh(),
    );
    _taps = NotificationTapRouter(
      router: _router,
      auth: widget.auth,
      taps: widget.notifications.watchTaps(),
    );
    _inApp = InAppNotificationCubit(
      pushes: widget.push.watchForegroundPushes(),
      canShow: (push) =>
          widget.auth.signedInUserId == push.recipientId &&
          screenShows(_router, push),
    );
    _router.routerDelegate.addListener(_screenChanged);
  }

  /// Not from within the router's own notification, which must finish first.
  void _screenChanged() => scheduleMicrotask(() {
    if (!_inApp.isClosed) _inApp.screenChanged();
  });

  @override
  void dispose() {
    unawaited(_sessionExpired.cancel());
    unawaited(_taps.dispose());
    _router.routerDelegate.removeListener(_screenChanged);
    unawaited(_inApp.close());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: widget.config),
        RepositoryProvider.value(value: widget.database),
        RepositoryProvider.value(value: widget.connectivity),
        RepositoryProvider.value(value: widget.auth),
        RepositoryProvider.value(value: widget.friends),
        RepositoryProvider.value(value: widget.messages),
        RepositoryProvider.value(value: widget.push),
        RepositoryProvider.value(value: widget.notifications),
      ],
      child: BlocProvider(
        create: (_) => ConnectivityCubit(widget.connectivity),
        // Dark only (Q35): with no darkTheme, the system setting has no effect.
        child: MaterialApp.router(
          title: 'Dusk Chat',
          theme: AppTheme.dark(),
          routerConfig: _router,
          // Above the navigator, and so above its dialogs and menus.
          builder: (context, child) => InAppNotificationHost(
            notifications: _inApp,
            onTap: (push) => _taps.open(NotificationTap.of(push)),
            child: child!,
          ),
        ),
      ),
    );
  }
}
