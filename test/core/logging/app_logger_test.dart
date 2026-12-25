import 'package:chat_app/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<(String, StackTrace?)> records;
  late AppLogger logger;

  setUp(() {
    records = [];
    logger = AppLogger(
      sink: (message, stackTrace) => records.add((message, stackTrace)),
    );
  });

  test('logs the event name', () {
    logger.log(LogEvent.uncaughtError);

    expect(records, [('uncaughtError', null)]);
  });

  test('logs only the type of an error, never its text', () {
    final stackTrace = StackTrace.current;

    logger.log(
      LogEvent.uncaughtError,
      error: const FormatException('message text, password, 123456'),
      stackTrace: stackTrace,
    );

    expect(records, [('uncaughtError: FormatException', stackTrace)]);
  });

  test('writes to the device log by default, without exception text', () {
    final lines = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => lines.add(message!);
    addTearDown(() => debugPrint = original);

    const AppLogger().log(
      LogEvent.uncaughtError,
      error: const FormatException('message text, password, 123456'),
      stackTrace: StackTrace.fromString('#0 main (main.dart:1)'),
    );
    debugPrint = original;

    expect(lines, [
      'chat_app: uncaughtError: FormatException\n#0 main (main.dart:1)',
    ]);
  });

  group('logUncaughtErrors', () {
    late FlutterExceptionHandler? onFlutterError;
    late bool Function(Object, StackTrace)? onPlatformError;

    setUp(() {
      onFlutterError = FlutterError.onError;
      onPlatformError = PlatformDispatcher.instance.onError;
    });

    void restore() {
      FlutterError.onError = onFlutterError;
      PlatformDispatcher.instance.onError = onPlatformError;
    }

    test('routes framework and platform errors through the logger', () {
      addTearDown(restore);
      logUncaughtErrors(logger);

      FlutterError.onError!(
        FlutterErrorDetails(exception: StateError('secret')),
      );
      final handled = PlatformDispatcher.instance.onError!(
        const FormatException('secret'),
        StackTrace.empty,
      );
      restore();

      expect(handled, isTrue);
      expect(records.map((record) => record.$1), [
        'uncaughtError: StateError',
        'uncaughtError: FormatException',
      ]);
    });
  });
}
