import 'dart:convert';

import 'package:chat_app/core/data/supabase_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final url = Uri.parse('https://project.supabase.co');
  const key = 'sb-project-auth-token';

  Future<String?> userId(Map<String, Object> stored) {
    SharedPreferences.setMockInitialValues(stored);
    return storedUserId(url);
  }

  test('reads the user of the stored session', () async {
    final session = jsonEncode({
      'access_token': 'token',
      'user': {'id': 'user-1'},
    });

    expect(await userId({key: session}), 'user-1');
  });

  test('is null without a stored session', () async {
    expect(await userId({}), isNull);
  });

  test("is null for another project's session", () async {
    final session = jsonEncode({
      'user': {'id': 'user-1'},
    });

    expect(await userId({'sb-other-auth-token': session}), isNull);
  });

  for (final (name, stored) in [
    ('is not JSON', 'garbled'),
    ('is not an object', '[1]'),
    ('has no user', '{}'),
    ('has a user without an ID', '{"user":{}}'),
  ]) {
    test('is null when the stored session $name', () async {
      expect(await userId({key: stored}), isNull);
    });
  }
}
