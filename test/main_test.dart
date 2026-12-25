import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('refuses to start a build made without a config file', () {
    expect(app.main, throwsA(isA<ConfigException>()));
  });
}
