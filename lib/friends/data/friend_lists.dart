import 'package:equatable/equatable.dart';

/// Another account in one of the friend lists.
class FriendUser extends Equatable {
  const new({
    required this.id,
    required this.username,
    required this.displayName,
  });

  final String id;
  final String username;
  final String displayName;

  @override
  List<Object?> get props => [id, username, displayName];
}

/// The signed-in account's pending requests and friends, in display order.
class FriendLists extends Equatable {
  const new({
    this.incoming = const [],
    this.outgoing = const [],
    this.friends = const [],
  });

  /// Requests to this account, newest first.
  final List<FriendUser> incoming;

  /// Requests from this account, newest first.
  final List<FriendUser> outgoing;

  /// A-Z by display name, ignoring case.
  final List<FriendUser> friends;

  bool get isEmpty => incoming.isEmpty && outgoing.isEmpty && friends.isEmpty;

  @override
  List<Object?> get props => [incoming, outgoing, friends];
}
