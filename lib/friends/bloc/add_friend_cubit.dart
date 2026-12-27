import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/username/username.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'add_friend_state.dart';

/// Finds a user by exact username.
class AddFriendCubit extends Cubit<AddFriendState> {
  new(this._friends) : super(const AddFriendIdle());

  final FriendsRepository _friends;

  /// Counts edits and searches, to drop the answer to a superseded search.
  int _request = 0;

  void queryChanged(String input) {
    _request++;
    emit(input.isEmpty ? const AddFriendIdle() : const AddFriendTyping());
  }

  Future<void> search(String input) async {
    if (input.isEmpty) return;
    final request = ++_request;
    final username = input.replaceFirst(RegExp('^@'), '').toLowerCase();
    if (!isValidUsername(username)) {
      emit(const AddFriendInvalid());
      return;
    }
    emit(const AddFriendSearching());
    AddFriendState result;
    try {
      final user = await _friends.search(username);
      result = user == null ? const AddFriendNotFound() : AddFriendFound(user);
    } on Object catch (error) {
      result = AddFriendFailed(AppErrorKind.of(error));
    }
    if (!isClosed && request == _request) emit(result);
  }

  /// An action left the user with [userId] in [relation].
  void relationChanged(String userId, FriendRelation relation) {
    final current = state;
    if (current is! AddFriendFound || current.user.id != userId) return;
    final user = current.user;
    emit(
      AddFriendFound(
        FoundUser(
          id: user.id,
          username: user.username,
          displayName: user.displayName,
          relation: relation,
        ),
      ),
    );
  }

  /// Sending a request to the user with [userId] failed.
  void sendFailed(String userId) {
    final current = state;
    if (current is! AddFriendFound || current.user.id != userId) return;
    emit(AddFriendFound(current.user, sendFailed: true));
  }

  /// Looks the shown user up again, keeping the result on screen meanwhile
  /// and if that fails.
  Future<void> reload() async {
    final current = state;
    if (current is! AddFriendFound) return;
    final request = ++_request;
    try {
      final user = await _friends.search(current.user.username);
      if (isClosed || request != _request) return;
      emit(user == null ? const AddFriendNotFound() : AddFriendFound(user));
    } on Exception {
      // The offline state shows itself, and the old result can be retried.
    }
  }
}
