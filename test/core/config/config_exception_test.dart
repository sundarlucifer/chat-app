import 'package:chat_app/core/config/config_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names itself and the problem', () {
    expect(
      const ConfigException('SUPABASE_URL is empty').toString(),
      'ConfigException: SUPABASE_URL is empty',
    );
  });
}
