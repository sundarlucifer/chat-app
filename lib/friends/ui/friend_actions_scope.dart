import 'dart:async';

import 'package:chat_app/friends/bloc/friend_actions_cubit.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/widgets/friend_action_notice.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Holds the friend actions of the Friends tab, and shows how they went. It
/// goes around the home screen, so that a running action and its notice
/// outlive a switch to another tab.
class FriendActionsScope extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          FriendActionsCubit(context.read<FriendsRepository>()),
      child: BlocListener<FriendActionsCubit, FriendActionsState>(
        listenWhen: (previous, current) => previous.outcome != current.outcome,
        listener: _onOutcome,
        child: child,
      ),
    );
  }

  void _onOutcome(BuildContext context, FriendActionsState state) {
    switch (state.outcome) {
      // The lists show how it went.
      case null || FriendActionDone():
        break;
      case FriendRequestGone(:final upToDate):
        showRequestGoneNotice(
          context,
          message: upToDate ? 'The list is up to date now.' : null,
        );
      case FriendActionFailed(:final action, :final user, :final kind):
        final actions = context.read<FriendActionsCubit>();
        showFailedActionNotice(
          context,
          kind,
          onRetry: () => unawaited(actions.perform(action, user)),
        );
    }
  }
}
