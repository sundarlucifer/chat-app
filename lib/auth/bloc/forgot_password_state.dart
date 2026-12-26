part of 'forgot_password_cubit.dart';

sealed class ForgotPasswordState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The form is waiting for the user.
final class ForgotPasswordEditing extends ForgotPasswordState {
  const new({this.invalidEmail = false});

  final bool invalidEmail;

  @override
  List<Object?> get props => [invalidEmail];
}

final class ForgotPasswordSubmitting extends ForgotPasswordState {
  const new();
}

final class ForgotPasswordFailed extends ForgotPasswordState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// A code is on its way to [email], if it has an account.
final class ForgotPasswordCodeRequested extends ForgotPasswordState {
  const new(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}
