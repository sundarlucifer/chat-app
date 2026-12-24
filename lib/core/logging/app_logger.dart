import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Everything the app can log.
///
/// The logger takes no free-form text, so message text, passwords and codes
/// can't be passed to it (Q68). Add a value for each new thing to log.
enum LogEvent { uncaughtError }

typedef LogSink = void Function(String message, StackTrace? stackTrace);

/// The only logging path in the app.
class AppLogger {
  const new({this._sink = _developerLog});

  final LogSink _sink;

  /// Records [event]. Only the type of [error] is written, because exception
  /// text can quote user data.
  void log(LogEvent event, {Object? error, StackTrace? stackTrace}) {
    final type = error == null ? '' : ': ${error.runtimeType}';
    _sink('${event.name}$type', stackTrace);
  }

  static void _developerLog(String message, StackTrace? stackTrace) =>
      developer.log(message, name: 'chat_app', stackTrace: stackTrace);
}

/// Sends uncaught errors to [logger] in place of Flutter's default dump, which
/// includes the exception text.
void logUncaughtErrors(AppLogger logger) {
  FlutterError.onError = (details) => logger.log(
    LogEvent.uncaughtError,
    error: details.exception,
    stackTrace: details.stack,
  );
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.log(LogEvent.uncaughtError, error: error, stackTrace: stackTrace);
    return true;
  };
}
