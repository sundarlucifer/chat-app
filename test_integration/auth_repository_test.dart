// The email step's repository calls against the local Supabase stack. Not part
// of `flutter test`; run it with `./tool/integration_test.sh`.
import 'dart:io';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, AuthFlowType, SupabaseClient;

void main() {
  test('a new email is unregistered and can be sent a code twice', () async {
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    final client = SupabaseClient(
      'http://127.0.0.1:54321',
      Platform.environment['ANON_KEY'] ??
          (throw StateError('Use ./tool/integration_test.sh')),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(client.dispose);
    addTearDown(connectivity.dispose);
    final auth = AuthRepository(client, connectivity);
    final email = 'repo-${DateTime.now().microsecondsSinceEpoch}@example.com';

    expect(await auth.isEmailRegistered(email), isFalse);
    await auth.requestCode(email);
    // Inside the server's per-email interval, so it is rate limited.
    await auth.requestCode(email);
  });
}
