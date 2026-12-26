part of 'sign_up_cubit.dart';

sealed class SignUpState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The form is waiting for the user.
final class SignUpEditing extends SignUpState {
  const new({this.invalidEmail = false});

  final bool invalidEmail;

  @override
  List<Object?> get props => [invalidEmail];
}

final class SignUpSubmitting extends SignUpState {
  const new();
}

/// The email belongs to a finished account.
final class SignUpEmailRegistered extends SignUpState {
  const new();
}

final class SignUpFailed extends SignUpState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// A code is on its way to [email].
final class SignUpCodeRequested extends SignUpState {
  const new(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}
