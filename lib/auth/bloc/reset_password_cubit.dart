import 'package:chat_app/auth/bloc/password_error.dart';
import 'package:chat_app/auth/bloc/resend_countdown.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'password_error.dart';

part 'reset_password_state.dart';

/// The emailed reset code and the new password.
///
/// The code signs in before the password is changed, and leaving in between
/// stays signed in (Q7).
///
/// Created right after a code is requested, which starts the resend countdown.
class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  new(this._auth, this.email)
    : super(ResetPasswordState(resendIn: ResendCountdown.duration.inSeconds)) {
    _countdown.start();
  }

  static const codeLength = 6;

  final AuthRepository _auth;

  /// Where the code was sent.
  final String email;

  late final _countdown = ResendCountdown(
    (seconds) => emit(state.copyWith(resendIn: seconds)),
  );

  bool _resendFailed = false;

  /// Drops the message about the last attempt.
  void codeChanged() {
    if (!state.busy) _emit(ResetPasswordStatus.editing);
  }

  /// A rejected code stays rejected: only [codeChanged] clears that.
  void passwordChanged() {
    if (state.busy) return;
    emit(
      state.copyWith(
        status: state.status == ResetPasswordStatus.badCode
            ? ResetPasswordStatus.badCode
            : ResetPasswordStatus.editing,
        passwordError: () => null,
      ),
    );
  }

  Future<void> submit({required String code, required String password}) async {
    if (state.busy ||
        state.status == ResetPasswordStatus.badCode ||
        code.length != codeLength) {
      return;
    }
    // Checked first, so that the code isn't spent on an unusable password.
    final error = PasswordError.of(password);
    if (error != null) {
      emit(state.copyWith(passwordError: () => error));
      return;
    }
    emit(
      state.copyWith(
        status: ResetPasswordStatus.submitting,
        passwordError: () => null,
      ),
    );
    try {
      // A code is accepted only once, so a retry goes on from there.
      if (!state.codeAccepted) {
        if (!await _auth.verifyResetCode(email, code)) {
          _emit(ResetPasswordStatus.badCode);
          return;
        }
        if (isClosed) return;
        emit(state.copyWith(codeAccepted: true));
      }
      await _auth.setPassword(password);
      _emit(
        await _auth.hasProfile()
            ? ResetPasswordStatus.finished
            : ResetPasswordStatus.unfinished,
      );
    } on Object catch (error) {
      _fail(error, resend: false);
    }
  }

  /// Asks for a new code, once the countdown is over.
  Future<void> resend() async {
    if (state.busy || state.resendIn > 0 || state.codeAccepted) return;
    _emit(ResetPasswordStatus.resending);
    try {
      await _auth.requestResetCode(email);
      if (isClosed) return;
      _countdown.start();
      emit(
        state.copyWith(
          status: ResetPasswordStatus.resent,
          resendIn: ResendCountdown.duration.inSeconds,
        ),
      );
    } on Object catch (error) {
      _fail(error, resend: true);
    }
  }

  /// Repeats the request that failed.
  Future<void> retry({required String code, required String password}) =>
      _resendFailed ? resend() : submit(code: code, password: password);

  @override
  Future<void> close() {
    _countdown.cancel();
    return super.close();
  }

  void _fail(Object error, {required bool resend}) {
    _resendFailed = resend;
    _emit(ResetPasswordStatus.failed, failure: AppErrorKind.of(error));
  }

  void _emit(ResetPasswordStatus status, {AppErrorKind? failure}) {
    if (isClosed) return;
    emit(state.copyWith(status: status, failure: failure));
  }
}
