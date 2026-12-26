import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'logout_state.dart';

/// Logging out, and the offer to do it anyway when that fails (Q29).
class LogoutCubit extends Cubit<LogoutState> {
  new(this._auth) : super(const LogoutIdle());

  final AuthRepository _auth;

  Future<void> logOut() => _run(_auth.logOut);

  /// Wipes and signs out without telling the server.
  Future<void> logOutAnyway() => _run(_auth.logOutAnyway);

  /// The user stays logged in after a failure that did not sign them out.
  void cancel() => emit(const LogoutIdle());

  Future<void> _run(Future<void> Function() logOut) async {
    if (state is LoggingOut) return;
    emit(const LoggingOut());
    try {
      await logOut();
      if (!isClosed) emit(const LoggedOut());
    } on Object catch (error) {
      if (isClosed) return;
      emit(
        LogoutFailed(
          AppErrorKind.of(error),
          signedOut: _auth.signedInEmail == null,
        ),
      );
    }
  }
}
