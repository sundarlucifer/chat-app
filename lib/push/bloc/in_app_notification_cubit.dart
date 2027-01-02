import 'dart:async';

import 'package:chat_app/push/data/incoming_push.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The in-app notification on show, if any (PRD 3.5).
class InAppNotificationState extends Equatable {
  const new({this.push, this.serial = 0});

  /// What it is about, or null when none is shown.
  final IncomingPush? push;

  /// Tells one notification from the next, even for equal pushes.
  final int serial;

  @override
  List<Object?> get props => [push, serial];
}

/// Decides which push is shown as an in-app notification, and for how long
/// (Q83).
class InAppNotificationCubit extends Cubit<InAppNotificationState> {
  new({required Stream<IncomingPush> pushes, required this._canShow})
    : super(const InAppNotificationState()) {
    _pushes = pushes.listen(_receive);
  }

  /// How long it stays when left alone.
  static const timeout = Duration(seconds: 4);

  /// Whether the account and the screen on show take a push.
  final bool Function(IncomingPush) _canShow;
  late final StreamSubscription<IncomingPush> _pushes;
  Timer? _timer;

  /// The newest push that arrived during a touch.
  IncomingPush? _held;
  bool _touched = false;
  bool _appVisible = true;
  bool _timesOut = true;

  /// A finger is on the notification: it stays, and is not replaced.
  void touch() {
    if (state.push == null) return;
    _touched = true;
    _timer?.cancel();
  }

  /// The touch ended without a tap or a dismissal.
  void release() {
    if (!_touched) return;
    _touched = false;
    final next = _held;
    _held = null;
    if (next == null) {
      _startTimer();
    } else {
      _show(next);
    }
  }

  /// The notification was opened, which also drops one held back.
  void open() => _hide();

  void dismiss() {
    final next = _held;
    _hide();
    if (next != null) _show(next);
  }

  /// Rechecks what is shown and held against the screen now on show.
  void screenChanged() {
    final held = _held;
    if (held != null && !_canShow(held)) _held = null;
    final shown = state.push;
    if (shown == null || _canShow(shown)) return;
    final next = _held;
    _hide();
    if (next != null) _show(next);
  }

  /// Off while the app is hidden or paused, and nothing is shown.
  void appVisibilityChanged(bool visible) {
    _appVisible = visible;
    if (!visible) _hide();
  }

  /// Off while a screen reader is on, which needs the time to reach it.
  void timeoutChanged(bool timesOut) {
    if (timesOut == _timesOut) return;
    _timesOut = timesOut;
    _startTimer();
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _pushes.cancel();
    await super.close();
  }

  void _receive(IncomingPush push) {
    if (!_appVisible || !_canShow(push)) return;
    if (_touched) {
      _held = push;
    } else {
      _show(push);
    }
  }

  void _show(IncomingPush push) {
    emit(InAppNotificationState(push: push, serial: state.serial + 1));
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_timesOut || _touched || state.push == null) return;
    _timer = Timer(timeout, _hide);
  }

  void _hide() {
    _timer?.cancel();
    _held = null;
    _touched = false;
    if (state.push != null) {
      emit(InAppNotificationState(serial: state.serial));
    }
  }
}
