import 'dart:async';

import 'package:clock/clock.dart';

/// The wait before another emailed code can be asked for (Q45).
class ResendCountdown {
  new(this._onTick);

  static const duration = Duration(seconds: 60);

  /// Called each second with the seconds left, down to 0.
  final void Function(int secondsLeft) _onTick;

  Timer? _ticker;

  /// Starts over, as after a code is sent.
  void start() {
    final startedAt = clock.now();
    cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (ticker) {
      // Read from the clock: ticks are late after time in the background.
      final left = duration - clock.now().difference(startedAt);
      final seconds = left.isNegative
          ? 0
          : (left.inMilliseconds / Duration.millisecondsPerSecond).ceil();
      if (seconds == 0) ticker.cancel();
      _onTick(seconds);
    });
  }

  void cancel() => _ticker?.cancel();
}
