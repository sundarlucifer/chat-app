part of 'reset_password_cubit.dart';

enum ResetPasswordStatus {
  /// The code and password are being typed.
  editing,
  submitting,

  /// The server refused the code: wrong or expired (Q76).
  badCode,

  /// A new code has been asked for.
  resending,

  /// A new code is on its way.
  resent,
  failed,

  /// Password changed on an account without a profile: account details next.
  unfinished,

  /// Password changed: into the app.
  finished,
}

final class ResetPasswordState extends Equatable {
  const new({
    required this.resendIn,
    this.status = ResetPasswordStatus.editing,
    this.failure,
    this.passwordError,
    this.codeAccepted = false,
  });

  final ResetPasswordStatus status;

  /// Seconds until another code can be asked for; 0 when it can be.
  final int resendIn;

  /// Set when [status] is [ResetPasswordStatus.failed].
  final AppErrorKind? failure;

  final PasswordError? passwordError;

  /// The code has signed in, so only the password is left to change.
  final bool codeAccepted;

  /// Whether a request is under way.
  bool get busy =>
      status == ResetPasswordStatus.submitting ||
      status == ResetPasswordStatus.resending;

  /// [failure] is dropped unless it is passed again with a new [status].
  ResetPasswordState copyWith({
    int? resendIn,
    ResetPasswordStatus? status,
    AppErrorKind? failure,
    PasswordError? Function()? passwordError,
    bool? codeAccepted,
  }) => ResetPasswordState(
    resendIn: resendIn ?? this.resendIn,
    status: status ?? this.status,
    failure: status == null ? this.failure : failure,
    passwordError: passwordError == null ? this.passwordError : passwordError(),
    codeAccepted: codeAccepted ?? this.codeAccepted,
  );

  @override
  List<Object?> get props => [
    status,
    resendIn,
    failure,
    passwordError,
    codeAccepted,
  ];
}
