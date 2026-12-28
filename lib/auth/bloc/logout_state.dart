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

/// Waiting for the user to accept that unsent messages are lost.
final class LogoutUnsent extends LogoutState {
  const new(this.count);

  final int count;

  @override
  List<Object?> get props => [count];
}

/// The log out stopped before it finished.
final class LogoutFailed extends LogoutState {
  const new(this.kind, {this.signedOut = false});

  final AppErrorKind kind;

  /// Whether the session had already gone, leaving only the wipe to retry.
  final bool signedOut;

  @override
  List<Object?> get props => [kind, signedOut];
}

/// The session is gone and the local data is wiped.
final class LoggedOut extends LogoutState {
  const new();
}
