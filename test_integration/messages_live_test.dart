// The live updates and catch-up of `MessagesRepository` against the local
// Supabase stack, as signed-in users. Not part of `flutter test`; run it with
// `./tool/integration_test.sh`.
import 'dart:async';
import 'dart:io';

import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AdminUserAttributes, AuthClientOptions, AuthFlowType, SupabaseClient;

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
Future<({String id, SupabaseClient client, MessagesRepository messages})>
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
    messages: MessagesRepository(client, connectivity, database),
  );
}

void main() {
  test('a message is announced to the recipient and fetched', () async {
    final maya = await _account('maya');
    final dana = await _account('dana');
    await maya.client.rpc<Object?>(
      'send_friend_request',
      params: {'p_recipient_id': dana.id},
    );
    await dana.client.rpc<Object?>(
      'accept_friend_request',
      params: {'p_sender_id': maya.id},
    );
    final events = StreamIterator(dana.messages.watchRemoteChanges());
    addTearDown(events.cancel);
    Future<void> next() async => expect(
      await events.moveNext().timeout(const Duration(seconds: 15)),
      isTrue,
    );
    // The first event says it is subscribed.
    await next();

    Future<List<String>> received() async {
      await dana.messages.refresh();
      final messages = await dana.messages.watchMessages(maya.id).first;
      return [for (final message in messages) message.body];
    }

    await maya.messages.send(dana.id, 'first');
    await maya.messages.flush();
    await next();
    expect(await received(), ['first']);

    // What dana has read reaches the sender.
    await maya.messages.refresh();
    expect(await maya.messages.watchPeerReadSeq(dana.id).first, 0);
    await dana.messages.markRead(maya.id, 1);
    await maya.messages.refresh();
    expect(await maya.messages.watchPeerReadSeq(dana.id).first, 1);
    final chat = (await dana.messages.watchChats().first)!.single;
    expect(
      chat.peerName,
      await maya.client
          .from('profiles')
          .select('display_name')
          .eq('id', maya.id)
          .single()
          .then((row) => row['display_name']),
    );
    expect(
      (await dana.messages.watchPeer(maya.id).first).username,
      await maya.client
          .from('profiles')
          .select('username')
          .eq('id', maya.id)
          .single()
          .then((row) => row['username']),
    );

    // More than a page, as after time offline.
    final bodies = [
      'first',
      for (var i = 0; i <= MessagesRepository.pageSize; i++) 'later $i',
    ];
    for (final body in bodies.skip(1)) {
      await maya.messages.send(dana.id, body);
    }
    await maya.messages.flush();
    expect(await received(), bodies);

    // A fresh device gets the newest page, and the older one on request.
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    addTearDown(connectivity.dispose);
    final device = MessagesRepository(dana.client, connectivity, database);
    Future<List<String>> shown() async {
      final messages = await device.watchMessages(maya.id).first;
      return [for (final message in messages) message.body];
    }

    await device.refresh();
    expect(await shown(), bodies.sublist(2));
    expect((await device.watchHistory(maya.id).first).hasOlder, isTrue);

    await device.loadOlder(maya.id);
    expect(await shown(), bodies);
    expect((await device.watchHistory(maya.id).first).hasOlder, isFalse);
  });
}
