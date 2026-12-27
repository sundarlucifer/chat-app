part of 'add_friend_cubit.dart';

sealed class AddFriendState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The field is empty.
final class AddFriendIdle extends AddFriendState {
  const new();
}

/// The field has a value that has not been searched.
final class AddFriendTyping extends AddFriendState {
  const new();
}

/// The submitted value is not a username, so nothing was asked.
final class AddFriendInvalid extends AddFriendState {
  const new();
}

final class AddFriendSearching extends AddFriendState {
  const new();
}

final class AddFriendNotFound extends AddFriendState {
  const new();
}

final class AddFriendFound extends AddFriendState {
  const new(this.user, {this.sendFailed = false});

  final FoundUser user;

  /// The last request to [user] failed, other than for the connection.
  final bool sendFailed;

  @override
  List<Object?> get props => [user, sendFailed];
}

final class AddFriendFailed extends AddFriendState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}
