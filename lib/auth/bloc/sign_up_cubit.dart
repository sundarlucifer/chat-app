import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'sign_up_state.dart';

/// Step 1 of signup: the email.
class SignUpCubit extends Cubit<SignUpState> {
  new(this._auth) : super(const SignUpEditing());

  /// Dot-separated, non-empty parts on both sides of the `@`, and a dot in
  /// the domain. The server has the final say.
  static final _email = RegExp(
    r"^[\w!#$%&'*+/=?^`{|}~-]+(\.[\w!#$%&'*+/=?^`{|}~-]+)*"
    r'@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$',
  );

  final AuthRepository _auth;

  void emailChanged() {
    if (state is! SignUpSubmitting) emit(const SignUpEditing());
  }

  /// Requests a code for [input], unless it already has a finished account.
  Future<void> submit(String input) async {
    if (state is SignUpSubmitting) return;
    final email = input.trim();
    if (!_email.hasMatch(email)) {
      emit(const SignUpEditing(invalidEmail: true));
      return;
    }
    emit(const SignUpSubmitting());
    try {
      if (await _auth.isEmailRegistered(email)) {
        _finish(const SignUpEmailRegistered());
        return;
      }
      await _auth.requestCode(email);
      _finish(SignUpCodeRequested(email));
    } on InvalidEmailException {
      _finish(const SignUpEditing(invalidEmail: true));
    } on Object catch (error) {
      _finish(SignUpFailed(AppErrorKind.of(error)));
    }
  }

  void _finish(SignUpState result) {
    if (!isClosed) emit(result);
  }
}
