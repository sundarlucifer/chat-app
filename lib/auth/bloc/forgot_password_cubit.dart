import 'package:chat_app/auth/bloc/email_format.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'forgot_password_state.dart';

/// The email to send a password reset code to.
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  new(this._auth) : super(const ForgotPasswordEditing());

  final AuthRepository _auth;

  void emailChanged() {
    if (state is! ForgotPasswordSubmitting) {
      emit(const ForgotPasswordEditing());
    }
  }

  Future<void> submit(String input) async {
    if (state is ForgotPasswordSubmitting) return;
    final email = input.trim();
    if (!isEmailAddress(email)) {
      emit(const ForgotPasswordEditing(invalidEmail: true));
      return;
    }
    emit(const ForgotPasswordSubmitting());
    try {
      await _auth.requestResetCode(email);
      _finish(ForgotPasswordCodeRequested(email));
    } on InvalidEmailException {
      _finish(const ForgotPasswordEditing(invalidEmail: true));
    } on Object catch (error) {
      _finish(ForgotPasswordFailed(AppErrorKind.of(error)));
    }
  }

  void _finish(ForgotPasswordState result) {
    if (!isClosed) emit(result);
  }
}
