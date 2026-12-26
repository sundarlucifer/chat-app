part of 'login_cubit.dart';

sealed class LoginState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The form is waiting for the user.
final class LoginEditing extends LoginState {
  const new({this.invalidCredentials = false});

  final bool invalidCredentials;

  @override
  List<Object?> get props => [invalidCredentials];
}

final class LoginSubmitting extends LoginState {
  const new();
}

final class LoginFailed extends LoginState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// Signed in, to an account that has or hasn't [finished] signup.
final class LoginSucceeded extends LoginState {
  const new({required this.finished});

  final bool finished;

  @override
  List<Object?> get props => [finished];
}
