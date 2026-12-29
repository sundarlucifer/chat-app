import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/push_repository.dart';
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
    super.key,
  });

  final AppConfig config;
  final AppDatabase database;
  final ConnectivityRepository connectivity;
  final AuthRepository auth;
  final FriendsRepository friends;
  final MessagesRepository messages;
  final PushRepository push;

  @override
  State<ChatApp> createState() => _ChatAppState();
}

class _ChatAppState extends State<ChatApp> {
  late final GoRouter _router = createRouter(auth: widget.auth);
  late final StreamSubscription<void> _sessionExpired;

  @override
  void initState() {
    super.initState();
    // Re-runs the router's redirect, which leaves signed-in screens.
    _sessionExpired = widget.auth.sessionExpired.listen(
      (_) => _router.refresh(),
    );
  }

  @override
  void dispose() {
    unawaited(_sessionExpired.cancel());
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
      ],
      child: BlocProvider(
        create: (_) => ConnectivityCubit(widget.connectivity),
        // Dark only (Q35): with no darkTheme, the system setting has no effect.
        child: MaterialApp.router(
          title: 'chat-app',
          theme: AppTheme.dark(),
          routerConfig: _router,
        ),
      ),
    );
  }
}
