import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/destructive_dialog.dart';
import 'package:chat_app/friends/bloc/unfriend_cubit.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Asks before unfriending [user], and stays open until the server has
/// answered. Used by the friend row and, later, the chat's app bar.
Future<void> showUnfriendDialog(BuildContext context, FriendUser user) {
  final friends = context.read<FriendsRepository>();
  final connectivity = context.read<ConnectivityCubit>();
  return showDialog<void>(
    context: context,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: connectivity),
        BlocProvider(create: (_) => UnfriendCubit(friends, user)),
      ],
      child: _UnfriendDialog(user),
    ),
  );
}

class _UnfriendDialog extends StatelessWidget {
  const new(this.user);

  final FriendUser user;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<UnfriendCubit, UnfriendState>(
          listenWhen: (_, state) => state is UnfriendDone,
          listener: (context, _) => Navigator.pop(context),
        ),
        BlocListener<ConnectivityCubit, ConnectivityStatus>(
          listenWhen: (_, status) => status == ConnectivityStatus.online,
          listener: (context, _) => context.read<UnfriendCubit>().reconnected(),
        ),
      ],
      child: _UnfriendContent(user),
    );
  }
}

class _UnfriendContent extends StatelessWidget {
  const new(this.user);

  final FriendUser user;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<UnfriendCubit>().state;
    final offline =
        context.watch<ConnectivityCubit>().state == ConnectivityStatus.offline;
    final busy = state is UnfriendInProgress || state is UnfriendDone;
    final failure = state is UnfriendFailed ? state.kind : null;

    final notice = switch ((offline, failure)) {
      _ when busy => null,
      (true, _) || (_, AppErrorKind.network) => (
        icon: Icons.wifi_off,
        text: "No connection. Try again once you're back online.",
      ),
      (_, AppErrorKind.unexpected) => (
        icon: Icons.error_outline,
        text: 'Something went wrong. Try again.',
      ),
      (_, null) => null,
    };

    return PopScope(
      // A request that has been sent can't be called off.
      canPop: !busy,
      child: DestructiveDialog(
        title: 'Unfriend ${user.displayName}?',
        message:
            "You won't be able to message each other. "
            'Your chat history stays.',
        notice: notice,
        confirmLabel: failure != null && !offline ? 'Try again' : 'Unfriend',
        inProgress: busy,
        onConfirm: offline
            ? null
            : () => unawaited(context.read<UnfriendCubit>().unfriend()),
        onCancel: busy ? null : () => Navigator.pop(context),
      ),
    );
  }
}
