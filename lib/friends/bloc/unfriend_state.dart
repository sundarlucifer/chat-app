part of 'unfriend_cubit.dart';

sealed class UnfriendState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Waiting for the confirmation.
final class UnfriendIdle extends UnfriendState {
  const new();
}

final class UnfriendInProgress extends UnfriendState {
  const new();
}

final class UnfriendDone extends UnfriendState {
  const new();
}

final class UnfriendFailed extends UnfriendState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}
