part of 'logout_cubit.dart';

sealed class LogoutState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

final class LogoutIdle extends LogoutState {
  const new();
}

final class LoggingOut extends LogoutState {
  const new();
}

/// The log out stopped before it finished.
final class LogoutFailed extends LogoutState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// The session is gone and the local data is wiped.
final class LoggedOut extends LogoutState {
  const new();
}
