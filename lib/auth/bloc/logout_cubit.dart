import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'logout_state.dart';

/// Logging out, and the offer to do it anyway when that fails (Q29).
class LogoutCubit extends Cubit<LogoutState> {
  new(this._auth, this._messages) : super(const LogoutIdle());

  final AuthRepository _auth;
  final MessagesRepository _messages;

  /// Logs out, unless that would lose messages: [LogoutUnsent] then waits for
  /// [confirm] or [cancel].
  Future<void> logOut() => _run(() async {
    final unsent = await _messages.unsentCount();
    if (unsent > 0) return LogoutUnsent(unsent);
    await _auth.logOut();
    return const LoggedOut();
  });

  /// Logs out although messages are unsent.
  Future<void> confirm() => _run(() async {
    await _auth.logOut();
    return const LoggedOut();
  });

  /// Wipes and signs out without telling the server.
  Future<void> logOutAnyway() => _run(() async {
    await _auth.logOutAnyway();
    return const LoggedOut();
  });

  /// The user stays logged in: they declined, or a failure did not sign them
  /// out.
  void cancel() => emit(const LogoutIdle());

  Future<void> _run(Future<LogoutState> Function() step) async {
    if (state is LoggingOut) return;
    emit(const LoggingOut());
    try {
      final next = await step();
      if (!isClosed) emit(next);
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
