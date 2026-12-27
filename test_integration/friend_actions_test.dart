// Simultaneous friend actions against the local Supabase stack, which need
// concurrent connections that pgTAP does not have. Not part of
// `flutter test`; run it with `./tool/integration_test.sh`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AdminUserAttributes, AuthClientOptions, AuthFlowType, SupabaseClient;

/// Enough rounds that unserialized sends would cross at least once.
const _rounds = 25;

SupabaseClient _client(String keyName) {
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
Future<SupabaseClient> _account(String name) async {
  final run = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final email = '$name-$run@example.test';
  final admin = _client('SERVICE_ROLE_KEY');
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
  final client = _client('ANON_KEY');
  await client.auth.signInWithPassword(email: email, password: 'correct horse');
  return client;
}

void main() {
  test('simultaneous crossing sends make exactly one friendship', () async {
    final first = await _account('cross');
    final second = await _account('other');
    final ids = [first.auth.currentUser!.id, second.auth.currentUser!.id]
      ..sort();
    Future<Object?> send(SupabaseClient from, SupabaseClient to) => from.rpc(
      'send_friend_request',
      params: {'p_recipient_id': to.auth.currentUser!.id},
    );

    for (var round = 0; round < _rounds; round++) {
      final replies = await Future.wait([
        send(first, second),
        send(second, first),
      ]);

      expect(replies, unorderedEquals(['sent', 'friends']), reason: '$round');
      expect(await first.from('friend_requests').select(), isEmpty);
      expect(
        await first.from('friendships').select('lower_user_id, higher_user_id'),
        [
          {'lower_user_id': ids.first, 'higher_user_id': ids.last},
        ],
      );
      expect(
        await first.rpc<Object?>(
          'unfriend',
          params: {'p_user_id': second.auth.currentUser!.id},
        ),
        'unfriended',
      );
    }
  });

  test('simultaneous repeats of one send make one request', () async {
    final sender = await _account('twice');
    final recipient = await _account('once');

    final replies = await Future.wait([
      for (var i = 0; i < 5; i++)
        sender.rpc<Object?>(
          'send_friend_request',
          params: {'p_recipient_id': recipient.auth.currentUser!.id},
        ),
    ]);

    expect(replies.where((reply) => reply == 'sent'), hasLength(1));
    expect(replies.where((reply) => reply == 'already_sent'), hasLength(4));
    expect(await recipient.from('friend_requests').select(), hasLength(1));
  });
}
