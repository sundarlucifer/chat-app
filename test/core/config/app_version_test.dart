import 'dart:io';

import 'package:chat_app/core/config/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('matches the version in pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .singleWhere((line) => line.startsWith('version:'));

    expect(line.split(' ').last.split('+').first, appVersion);
  });
}
