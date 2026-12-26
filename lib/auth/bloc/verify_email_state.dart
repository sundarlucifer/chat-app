part of 'verify_email_cubit.dart';

enum VerifyEmailStatus {
  /// The code is being typed.
  editing,
  submitting,
  wrongCode,
  expiredCode,

  /// A new code has been asked for.
  resending,

  /// A new code is on its way.
  resent,
  failed,

  /// Signed in without a profile: account details come next.
  verified,

  /// Signed in to a finished account.
  finished,
}

final class VerifyEmailState extends Equatable {
  const new({required this.status, required this.resendIn, this.failure});

  final VerifyEmailStatus status;

  /// Seconds until another code can be asked for; 0 when it can be.
  final int resendIn;

  /// Set when [status] is [VerifyEmailStatus.failed].
  final AppErrorKind? failure;

  /// Whether a request is under way.
  bool get busy =>
      status == VerifyEmailStatus.submitting ||
      status == VerifyEmailStatus.resending;

  @override
  List<Object?> get props => [status, resendIn, failure];
}
