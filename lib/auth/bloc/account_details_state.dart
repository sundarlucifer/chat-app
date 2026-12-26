part of 'account_details_cubit.dart';

enum PasswordError { tooShort, tooLong }

sealed class AccountDetailsState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The form is waiting for the user, with what is wrong in it.
final class AccountDetailsEditing extends AccountDetailsState {
  const new({
    this.passwordError,
    this.invalidDisplayName = false,
    this.invalidUsername = false,
    this.usernameTaken = false,
  });

  final PasswordError? passwordError;
  final bool invalidDisplayName;
  final bool invalidUsername;
  final bool usernameTaken;

  bool get hasErrors =>
      passwordError != null ||
      invalidDisplayName ||
      invalidUsername ||
      usernameTaken;

  @override
  List<Object?> get props => [
    passwordError,
    invalidDisplayName,
    invalidUsername,
    usernameTaken,
  ];
}

final class AccountDetailsSubmitting extends AccountDetailsState {
  const new();
}

final class AccountDetailsFailed extends AccountDetailsState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// The account is set up.
final class AccountDetailsCompleted extends AccountDetailsState {
  const new();
}

/// Signed out, to start again with another email.
final class AccountDetailsAbandoned extends AccountDetailsState {
  const new();
}
