import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'login_state.dart';

/// Login with email and password.
class LoginCubit extends Cubit<LoginState> {
  new(this._auth) : super(const LoginEditing());

  final AuthRepository _auth;

  /// Clears what the last attempt reported.
  void edited() {
    if (state is! LoginSubmitting) emit(const LoginEditing());
  }

  Future<void> submit({required String email, required String password}) async {
    if (state is LoginSubmitting) return;
    emit(const LoginSubmitting());
    var signedIn = false;
    try {
      signedIn = await _auth.logIn(email.trim(), password);
      _finish(
        signedIn
            ? LoginSucceeded(finished: await _auth.hasProfile())
            : const LoginEditing(invalidCredentials: true),
      );
    } on Object catch (error) {
      // Without knowing where the account belongs, start over.
      if (signedIn) _auth.signOutLocally();
      _finish(LoginFailed(AppErrorKind.of(error)));
    }
  }

  void _finish(LoginState result) {
    if (!isClosed) emit(result);
  }
}
