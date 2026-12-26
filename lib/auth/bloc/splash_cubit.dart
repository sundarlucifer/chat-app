import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Where the stored session leads.
enum SplashState { checking, signedOut, unfinished, finished }

/// Checks the stored session at app start.
class SplashCubit extends Cubit<SplashState> {
  new(this._auth) : super(SplashState.checking);

  final AuthRepository _auth;

  Future<void> check() async {
    // Always awaited, so a listener added after this call still hears it.
    final result = await _sessionState();
    if (!isClosed) emit(result);
  }

  Future<SplashState> _sessionState() async {
    if (_auth.signedInEmail == null) return SplashState.signedOut;
    try {
      return await _auth.hasProfile()
          ? SplashState.finished
          : SplashState.unfinished;
    } on Object {
      // A finished account is remembered on this device, so one that has to be
      // asked about, and can't be, is taken as unfinished (Q73).
      return SplashState.unfinished;
    }
  }
}
