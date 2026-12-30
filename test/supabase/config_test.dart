import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reads `key` from `[table]` in the local Supabase config, as written.
String? setting(String table, String key) {
  String? current;
  for (final line in File('supabase/config.toml').readAsLinesSync()) {
    final header = RegExp(r'^\s*\[([^\]]+)\]').firstMatch(line);
    if (header != null) {
      current = header.group(1);
    } else if (current == table) {
      final entry = RegExp(r'^\s*(\w+)\s*=\s*([^#]*?)\s*(#.*)?$');
      final match = entry.firstMatch(line);
      if (match?.group(1) == key) return match!.group(2);
    }
  }
  return null;
}

void main() {
  test('codes expire after 3600 seconds (Q46)', () {
    expect(setting('auth.email', 'otp_expiry'), '3600');
  });

  test('email confirmation is on, with 6-digit codes (Q5)', () {
    expect(setting('auth.email', 'enable_confirmations'), 'true');
    expect(setting('auth.email', 'otp_length'), '6');
  });

  test('passwords need at least 8 characters', () {
    expect(setting('auth', 'minimum_password_length'), '8');
  });

  test('anonymous sign-ins are off', () {
    expect(setting('auth', 'enable_anonymous_sign_ins'), 'false');
  });

  for (final name in ['confirmation', 'magic_link', 'recovery']) {
    test('the $name email sends the code and no link', () {
      final path = setting('auth.email.template.$name', 'content_path');
      expect(path, isNotNull);

      final body = File(path!.replaceAll('"', '')).readAsStringSync();
      expect(body, contains('{{ .Token }}'));
      expect(body, isNot(contains('.ConfirmationURL')));
      expect(body, isNot(contains('.TokenHash')));
      expect(body, isNot(contains('href')));
    });
  }
}
