// The friend queries and live updates of `FriendsRepository` against the local
// Supabase stack, as signed-in users. Not part of `flutter test`; run it with
// `./tool/integration_test.sh`.
import 'dart:async';
import 'dart:io';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AdminUserAttributes,
        AuthClientOptions,
        AuthFlowType,
        RealtimeChannelConfig,
        SupabaseClient;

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

/// A new, finished, signed-in account and its repository.
Future<({String id, SupabaseClient client, FriendsRepository friends})>
_account(String name) async {
  final run = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final email = '$name-$run@example.test';
  final admin = _client('SERVICE_ROLE_KEY');
  final created = await admin.auth.admin.createUser(
    AdminUserAttributes(
      email: email,
      password: 'correct horse',
      emailConfirm: true,
    ),
  );
  final id = created.user!.id;
  await admin.from('profiles').insert({
    'id': id,
    'username': '${name}_$run',
    'display_name': name,
  });
  final client = _client('ANON_KEY');
  await client.auth.signInWithPassword(email: email, password: 'correct horse');
  final database = AppDatabase(NativeDatabase.memory());
  addTearDown(database.close);
  final connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
  addTearDown(connectivity.dispose);
  return (
    id: id,
    client: client,
    friends: FriendsRepository(client, connectivity, database),
  );
}

/// The events of [changes], one at a time.
StreamIterator<void> _watch(Stream<void> changes) {
  final events = StreamIterator(changes);
  addTearDown(events.cancel);
  return events;
}

Future<void> _next(StreamIterator<void> events) async => expect(
  await events.moveNext().timeout(const Duration(seconds: 15)),
  isTrue,
);

void main() {
  test('each change reaches both people and can be fetched', () async {
    final maya = await _account('maya');
    final dana = await _account('dana');
    final mayaEvents = _watch(maya.friends.watchRemoteChanges());
    final danaEvents = _watch(dana.friends.watchRemoteChanges());
    // The first event of each says it is subscribed.
    await _next(mayaEvents);
    await _next(danaEvents);

    Future<void> change(String function, Map<String, Object> params) async {
      await maya.client.rpc<Object?>(function, params: params);
      await _next(mayaEvents);
      await _next(danaEvents);
      await maya.friends.refresh();
      await dana.friends.refresh();
    }

    await change('send_friend_request', {'p_recipient_id': dana.id});
    var lists = (await dana.friends.watchLists().first)!;
    expect(lists.incoming.single.id, maya.id);
    expect((await maya.friends.watchLists().first)!.outgoing, hasLength(1));

    // A delete.
    await change('cancel_friend_request', {'p_recipient_id': dana.id});
    lists = (await dana.friends.watchLists().first)!;
    expect(lists.incoming, isEmpty);

    await change('send_friend_request', {'p_recipient_id': dana.id});
    await dana.client.rpc<Object?>(
      'accept_friend_request',
      params: {'p_sender_id': maya.id},
    );
    // A removed request and a new friendship.
    for (final events in [mayaEvents, danaEvents]) {
      await _next(events);
      await _next(events);
    }
    await maya.friends.refresh();
    expect(
      (await maya.friends.watchLists().first)!.friends.single.displayName,
      'dana',
    );

    await change('unfriend', {'p_user_id': dana.id});
    expect((await dana.friends.watchLists().first)!.friends, isEmpty);
  });

  test('listening again straight after cancelling joins again', () async {
    final maya = await _account('maya');
    final dana = await _account('dana');
    final first = StreamIterator(maya.friends.watchRemoteChanges());
    await _next(first);

    // As when the app is hidden and shown at once: not waited for.
    unawaited(first.cancel());
    final events = _watch(maya.friends.watchRemoteChanges());
    await _next(events);

    await dana.client.rpc<Object?>(
      'send_friend_request',
      params: {'p_recipient_id': maya.id},
    );
    await _next(events);
  });

  test("another user's topic cannot be joined", () async {
    final maya = await _account('maya');
    final other = await _account('nosy');
    final joined = Completer<String>();
    final channel = other.client.channel(
      'friends:${maya.id}',
      opts: const RealtimeChannelConfig(private: true),
    );
    addTearDown(() => other.client.removeChannel(channel));

    channel.subscribe((status, [_]) {
      if (!joined.isCompleted) joined.complete(status.name);
    });

    expect(
      await joined.future.timeout(const Duration(seconds: 15)),
      isNot('subscribed'),
    );
  });
}
