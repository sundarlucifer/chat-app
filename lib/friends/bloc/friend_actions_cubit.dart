import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'friend_actions_state.dart';

/// Sends, cancels, accepts and declines friend requests, on the Friends tab
/// and on "Add friend". Nothing is queued: an action that fails is dropped.
class FriendActionsCubit extends Cubit<FriendActionsState> {
  new(this._friends) : super(const FriendActionsState());

  final FriendsRepository _friends;

  /// Does nothing while another action on [user] is running.
  Future<void> perform(FriendAction action, FriendUser user) async {
    // A notice's "Try again" can outlive the screen.
    if (isClosed || state.inProgress.containsKey(user.id)) return;
    emit(
      FriendActionsState(inProgress: {...state.inProgress, user.id: action}),
    );
    FriendActionOutcome outcome;
    try {
      final relation = await _friends.perform(action, user);
      outcome = relation == null
          ? FriendRequestGone(user, upToDate: await _refreshLists())
          : FriendActionDone(user, relation);
    } on Exception catch (error) {
      outcome = FriendActionFailed(action, user, AppErrorKind.of(error));
    }
    if (isClosed) return;
    emit(
      FriendActionsState(
        inProgress: {...state.inProgress}..remove(user.id),
        outcome: outcome,
      ),
    );
  }

  /// The server has moved on: finds out where to. False if that failed.
  Future<bool> _refreshLists() async {
    try {
      await _friends.refresh();
      return true;
    } on Exception {
      // The request is already dropped from the cache.
      return false;
    }
  }
}
