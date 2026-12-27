import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'unfriend_state.dart';

/// Ends the friendship with one user, for the confirmation dialog.
class UnfriendCubit extends Cubit<UnfriendState> {
  new(this._friends, this._user) : super(const UnfriendIdle());

  final FriendsRepository _friends;
  final FriendUser _user;

  Future<void> unfriend() async {
    if (state is UnfriendInProgress || state is UnfriendDone) return;
    emit(const UnfriendInProgress());
    UnfriendState result;
    try {
      await _friends.unfriend(_user);
      result = const UnfriendDone();
    } on Exception catch (error) {
      result = UnfriendFailed(AppErrorKind.of(error));
    }
    if (!isClosed) emit(result);
  }

  /// A network failure says nothing once the connection is back.
  void reconnected() {
    if (state == const UnfriendFailed(AppErrorKind.network)) {
      emit(const UnfriendIdle());
    }
  }
}
