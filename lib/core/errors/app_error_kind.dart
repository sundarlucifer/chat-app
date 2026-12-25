import 'dart:async';
import 'dart:io';

import 'package:chat_app/core/errors/network_exception.dart';

/// The only two failures the UI distinguishes (Q68).
///
/// UI code keeps this instead of the exception, so exception text and status
/// codes can't reach a screen.
enum AppErrorKind {
  /// Treated as offline (Q59).
  network('No connection'),
  unexpected('Something went wrong. Try again.');

  new(this.message);

  /// Maps any thrown object to the kind of failure to show.
  static AppErrorKind of(Object error) => switch (error) {
    NetworkException() ||
    SocketException() ||
    TlsException() ||
    HttpException() ||
    WebSocketException() ||
    TimeoutException() => network,
    _ => unexpected,
  };

  /// One-line text for a snackbar or notice.
  final String message;
}
