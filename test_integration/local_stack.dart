// Clients of the local Supabase stack, shared by the tests here.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AdminUserAttributes, AuthClientOptions, AuthFlowType, SupabaseClient;

SupabaseClient localClient(String keyName) {
  final client = SupabaseClient(
    'http://127.0.0.1:54321',
    Platform.environment[keyName] ??
        (throw StateError('Use ./tool/integration_test.sh')),
    authOptions: const AuthClientOptions(
      autoRefreshToken: false,
      authFlowType: AuthFlowType.implicit,
    ),
  );
  addTearDown(client.dispose);
  return client;
}

/// A signed-in client of a new, finished account.
Future<SupabaseClient> newAccount(String name) async {
  final run = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final email = '$name-$run@example.test';
  final admin = localClient('SERVICE_ROLE_KEY');
  final response = await admin.auth.admin.createUser(
    AdminUserAttributes(
      email: email,
      password: 'correct horse',
      emailConfirm: true,
    ),
  );
  await admin.from('profiles').insert({
    'id': response.user!.id,
    'username': '${name}_$run',
    'display_name': name,
  });
  final client = localClient('ANON_KEY');
  await client.auth.signInWithPassword(email: email, password: 'correct horse');
  return client;
}
