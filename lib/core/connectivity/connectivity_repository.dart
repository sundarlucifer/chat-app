import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';

/// Decides whether the app is offline (Q59).
///
/// Offline when the OS reports no network, or when a request or the Realtime
/// connection reports a network error. Only a successful request clears it.
///
/// `data` code wraps each request in [track]; a connection with no single
/// result, such as Realtime, uses [reportSuccess] and [reportFailure].
class ConnectivityRepository {
  new({required Stream<bool> hasNetwork}) {
    _osSubscription = hasNetwork.listen((hasNetwork) {
      if (!hasNetwork) {
        _set(ConnectivityStatus.offline);
      } else if (_status == ConnectivityStatus.offline) {
        _networkRestored.add(null);
      }
    });
  }

  final _changes = StreamController<ConnectivityStatus>.broadcast();
  final _networkRestored = StreamController<void>.broadcast();
  late final StreamSubscription<bool> _osSubscription;
  ConnectivityStatus _status = ConnectivityStatus.online;
  int _successCount = 0;

  ConnectivityStatus get status => _status;

  /// Each new [status].
  Stream<ConnectivityStatus> get changes => _changes.stream;

  /// The OS reports a network again while offline. Status stays offline until
  /// a request succeeds, so this is the moment to try one.
  Stream<void> get networkRestored => _networkRestored.stream;

  /// Runs [request] and records how it went. Errors are rethrown.
  ///
  /// A failure is not recorded if a success was reported after [request]
  /// started, since that success is newer evidence.
  ///
  /// [request] must already turn SDK network errors into exceptions that
  /// [AppErrorKind.of] recognises.
  Future<T> track<T>(Future<T> Function() request) async {
    final successCountAtStart = _successCount;
    try {
      final result = await request();
      reportSuccess();
      return result;
    } on Object catch (error) {
      if (_successCount == successCountAtStart) reportFailure(error);
      rethrow;
    }
  }

  void reportSuccess() {
    _successCount++;
    _set(ConnectivityStatus.online);
  }

  /// Ignores errors that aren't from the network.
  void reportFailure(Object error) {
    if (AppErrorKind.of(error) == AppErrorKind.network) {
      _set(ConnectivityStatus.offline);
    }
  }

  Future<void> dispose() async {
    await _osSubscription.cancel();
    await _changes.close();
    await _networkRestored.close();
  }

  void _set(ConnectivityStatus status) {
    if (status == _status || _changes.isClosed) return;
    _status = status;
    _changes.add(status);
  }
}
