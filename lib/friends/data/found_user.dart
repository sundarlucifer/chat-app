import 'package:equatable/equatable.dart';

/// How a searched-for user relates to the signed-in one.
enum FriendRelation {
  /// Neither friends nor a pending request.
  none,

  /// The signed-in user.
  self,

  friends,

  /// The signed-in user has sent them a request.
  outgoing,

  /// They have sent the signed-in user a request.
  incoming,
}

/// The account a username search found.
final class FoundUser extends Equatable {
  const new({
    required this.id,
    required this.username,
    required this.displayName,
    required this.relation,
  });

  final String id;
  final String username;
  final String displayName;
  final FriendRelation relation;

  @override
  List<Object?> get props => [id, username, displayName, relation];
}
