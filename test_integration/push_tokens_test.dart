// PushRepository against the local stack; FCM is faked.
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import 'local_stack.dart';

void main() {
  PushRepository device(SupabaseClient client, String token) {
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    addTearDown(connectivity.dispose);
    return PushRepository(
      client,
      connectivity,
      initialize: () async {},
      fetchToken: () async => token,
      tokenRefreshes: () => const Stream.empty(),
    );
  }

  Future<String?> tokenOf(SupabaseClient account) async {
    final row = await localClient('SERVICE_ROLE_KEY')
        .from('push_tokens')
        .select('token')
        .eq('user_id', account.auth.currentUser!.id)
        .maybeSingle();
    return row?['token'] as String?;
  }

  test('a token follows the latest account, and log out removes only the '
      'current one', () async {
    final run = DateTime.now().microsecondsSinceEpoch;
    final alice = await newAccount('alice');
    final bob = await newAccount('bob');
    final phone = device(alice, 'phone-$run');
    final tablet = device(alice, 'tablet-$run');

    await phone.registration()();
    await tablet.registration()();
    expect(await tokenOf(alice), 'tablet-$run');

    await phone.unregister();
    expect(await tokenOf(alice), 'tablet-$run');

    await device(bob, 'tablet-$run').registration()();
    expect(await tokenOf(alice), isNull);
    expect(await tokenOf(bob), 'tablet-$run');

    await device(bob, 'tablet-$run').unregister();
    expect(await tokenOf(bob), isNull);
  });
}
