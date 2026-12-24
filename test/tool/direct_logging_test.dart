import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Everything that writes to the console or device log.
final _directLogging = RegExp(
  r'\b(print|debugPrint\w*|stdout|stderr)\b|dart:developer',
);

bool _logsDirectly(String source) => source
    .split('\n')
    .where((line) => !line.trimLeft().startsWith('//'))
    .any(_directLogging.hasMatch);

void main() {
  test('detects direct logging', () {
    expect(_logsDirectly("print('a');"), isTrue);
    expect(_logsDirectly('debugPrint(text);'), isTrue);
    expect(_logsDirectly('list.forEach(print);'), isTrue);
    expect(_logsDirectly("import 'dart:developer';"), isTrue);
    expect(_logsDirectly('// print is not allowed'), isFalse);
    expect(_logsDirectly('logger.log(LogEvent.uncaughtError);'), isFalse);
  });

  test('only the logger writes logs', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => !file.path.startsWith('lib/core/logging/'))
        .where((file) => _logsDirectly(file.readAsStringSync()))
        .map((file) => file.path);

    expect(offenders, isEmpty);
  });
}
