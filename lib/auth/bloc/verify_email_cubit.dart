import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'verify_email_state.dart';

/// Step 2 of signup: the emailed code.
///
/// Created right after a code is requested, so it takes the time of its own
/// creation as when that code was sent.
class VerifyEmailCubit extends Cubit<VerifyEmailState> {
  new(this._auth, this.email, {DateTime Function() now = DateTime.now})
    : _now = now,
      super(
        VerifyEmailState(
          status: VerifyEmailStatus.editing,
          resendIn: resendCooldown.inSeconds,
        ),
      ) {
    _codeSent();
  }

  static const codeLength = 6;
  static const resendCooldown = Duration(seconds: 60);

  /// The server's `otp_expiry`.
  static const codeLifetime = Duration(hours: 1);

  final AuthRepository _auth;

  /// Where the code was sent.
  final String email;

  final DateTime Function() _now;
  late DateTime _sentAt;
  Timer? _ticker;

  /// The code has been accepted, which can only happen once.
  bool _accepted = false;
  bool _resendFailed = false;

  /// Drops the message about the last attempt.
  void codeChanged() {
    if (!state.busy) _emit(VerifyEmailStatus.editing);
  }

  Future<void> submit(String code) async {
    if (state.busy || code.length != codeLength) return;
    _emit(VerifyEmailStatus.submitting);
    try {
      if (!_accepted) {
        _accepted = await _auth.verifyCode(email, code);
        if (!_accepted) {
          // The server doesn't say why, so go by the age of the code.
          _emit(
            _now().difference(_sentAt) > codeLifetime
                ? VerifyEmailStatus.expiredCode
                : VerifyEmailStatus.wrongCode,
          );
          return;
        }
      }
      _emit(
        await _auth.hasProfile()
            ? VerifyEmailStatus.finished
            : VerifyEmailStatus.verified,
      );
    } on Object catch (error) {
      _fail(error, resend: false);
    }
  }

  /// Asks for a new code, once the countdown is over.
  Future<void> resend() async {
    if (state.busy || state.resendIn > 0) return;
    _emit(VerifyEmailStatus.resending);
    try {
      await _auth.requestCode(email);
      if (isClosed) return;
      _codeSent();
      emit(
        VerifyEmailState(
          status: VerifyEmailStatus.resent,
          resendIn: resendCooldown.inSeconds,
        ),
      );
    } on Object catch (error) {
      _fail(error, resend: true);
    }
  }

  /// Repeats the request that failed.
  Future<void> retry(String code) => _resendFailed ? resend() : submit(code);

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }

  void _codeSent() {
    _sentAt = _now();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (ticker) {
      // Read from the clock: ticks are late after time in the background.
      final left = resendCooldown - _now().difference(_sentAt);
      final seconds = left.isNegative
          ? 0
          : (left.inMilliseconds / Duration.millisecondsPerSecond).ceil();
      if (seconds == 0) ticker.cancel();
      emit(
        VerifyEmailState(
          status: state.status,
          resendIn: seconds,
          failure: state.failure,
        ),
      );
    });
  }

  void _fail(Object error, {required bool resend}) {
    _resendFailed = resend;
    _emit(VerifyEmailStatus.failed, failure: AppErrorKind.of(error));
  }

  void _emit(VerifyEmailStatus status, {AppErrorKind? failure}) {
    if (isClosed) return;
    emit(
      VerifyEmailState(
        status: status,
        resendIn: state.resendIn,
        failure: failure,
      ),
    );
  }
}
