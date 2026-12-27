part of 'friend_actions_cubit.dart';

final class FriendActionsState extends Equatable {
  const new({this.inProgress = const {}, this.outcome});

  /// The running action for each user id.
  final Map<String, FriendAction> inProgress;

  /// How the last action to finish went. Null once another one starts.
  final FriendActionOutcome? outcome;

  @override
  List<Object?> get props => [inProgress, outcome];
}

sealed class FriendActionOutcome extends Equatable {
  const new(this.user);

  final FriendUser user;

  @override
  List<Object?> get props => [user];
}

final class FriendActionDone extends FriendActionOutcome {
  const new(super.user, this.relation);

  final FriendRelation relation;

  @override
  List<Object?> get props => [user, relation];
}

/// The request had already been cancelled or answered.
final class FriendRequestGone extends FriendActionOutcome {
  const new(super.user, {required this.upToDate});

  /// Whether the lists were fetched again afterwards.
  final bool upToDate;

  @override
  List<Object?> get props => [user, upToDate];
}

final class FriendActionFailed extends FriendActionOutcome {
  const new(this.action, super.user, this.kind);

  final FriendAction action;
  final AppErrorKind kind;

  @override
  List<Object?> get props => [action, user, kind];
}
