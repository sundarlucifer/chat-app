import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// What the connection banner shows.
enum SyncStatus { online, offline, reconnecting }

/// One part of the catch-up. It must report its requests to
/// [ConnectivityRepository].
typedef SyncStep = Future<void> Function();

/// Brings the local database up to date (PRD 3.4).
///
/// Runs the steps in order when created, on [resume], on each event of the
/// triggers, and when the app comes back online. While offline it tries every
/// [retryInterval], since only a successful request clears offline, and so it
/// does after a catch-up that could not reach the server.
class SyncCubit extends Cubit<SyncStatus> {
  new({
    required this._steps,
    required this._connectivity,
    this._triggers = const [],
  }) : super(SyncStatus.online) {
    _connectivityChanges = _connectivity.changes.listen(
      (_) => _onConnectivity(),
    );
    _listenToTriggers();
    unawaited(sync());
  }

  static const retryInterval = Duration(seconds: 10);

  final List<SyncStep> _steps;
  final ConnectivityRepository _connectivity;

  /// Each opens a stream that is cancelled while paused, so that its source can
  /// stop using the network.
  final Iterable<Stream<void> Function()> _triggers;
  late final StreamSubscription<void> _connectivityChanges;
  List<StreamSubscription<void>> _triggerSubscriptions = const [];
  Timer? _retryTimer;
  bool _running = false;
  bool _again = false;
  bool _paused = false;

  /// Whether the last run could not reach the server. The app may still be
  /// online, when a newer request has got through.
  bool _behind = false;

  /// Whether the app has been offline since the last catch-up.
  bool _recovering = false;

  /// Whether the running catch-up shows as reconnecting before any request of
  /// it has got through.
  bool _announced = false;

  bool get _offline => _connectivity.status == ConnectivityStatus.offline;

  /// Runs the steps, or has them run once more if they are running.
  ///
  /// With [announce], there is reason to expect the connection is back.
  Future<void> sync({bool announce = false}) async {
    if (_paused || isClosed) return;
    _announced = _announced || announce;
    if (_running) {
      _again = true;
      _update();
      return;
    }
    _running = true;
    do {
      _again = false;
      _update();
      await _runSteps();
    } while (_again && !_paused && !isClosed);
    _running = false;
    _announced = false;
    _update();
  }

  /// Stops all syncing, for while the app is in the background.
  void pause() {
    _paused = true;
    unawaited(_cancelTriggers());
    _update();
  }

  void resume() {
    if (_paused && !isClosed) {
      _paused = false;
      _listenToTriggers();
    }
    unawaited(sync(announce: true));
  }

  void _listenToTriggers() {
    _triggerSubscriptions = [
      for (final trigger in _triggers)
        trigger().listen((_) => unawaited(sync(announce: true))),
    ];
  }

  Future<void> _cancelTriggers() async {
    final subscriptions = _triggerSubscriptions;
    _triggerSubscriptions = const [];
    await Future.wait([
      for (final subscription in subscriptions) subscription.cancel(),
    ]);
  }

  Future<void> _runSteps() async {
    _behind = false;
    try {
      for (final step in _steps) {
        if (_paused || isClosed) return;
        await step();
      }
      if (!_offline) _recovering = false;
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      if (AppErrorKind.of(error) == AppErrorKind.network) {
        _behind = true;
        _again = false;
      } else {
        // The server answered, so there is nothing left to reconnect to.
        _recovering = false;
        addError(error, stackTrace);
      }
    }
  }

  void _onConnectivity() {
    _update();
    if (!_offline && _recovering && !_running) unawaited(sync());
  }

  void _update() {
    if (isClosed) return;
    if (_offline) _recovering = true;
    if ((_offline || _behind) && !_paused) {
      _retryTimer ??= Timer.periodic(retryInterval, (_) => unawaited(sync()));
    } else {
      _retryTimer?.cancel();
      _retryTimer = null;
    }
    final reconnecting = _offline ? _running && _announced : _recovering;
    emit(
      reconnecting
          ? SyncStatus.reconnecting
          : (_offline ? SyncStatus.offline : SyncStatus.online),
    );
  }

  @override
  Future<void> close() async {
    _retryTimer?.cancel();
    await Future.wait([_connectivityChanges.cancel(), _cancelTriggers()]);
    await super.close();
  }
}
