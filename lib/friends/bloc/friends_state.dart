import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:equatable/equatable.dart';

sealed class FriendsState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Nothing cached yet, and the first fetch is running.
final class FriendsLoading extends FriendsState {
  const new();
}

/// Nothing cached, and the fetch failed.
final class FriendsLoadFailed extends FriendsState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

final class FriendsLoaded extends FriendsState {
  const new(this.lists);

  final FriendLists lists;

  @override
  List<Object?> get props => [lists];
}
