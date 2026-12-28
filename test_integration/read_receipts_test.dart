// `mark_read`, the unread count and their live updates against the local
// Supabase stack, as signed-in users. Not part of `flutter test`; run it with
// `./tool/integration_test.sh`.
import 'dart:async';

import 'package:chat_app/chat/data/conversation_id.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/data/private_broadcast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:uuid/uuid.dart';

import 'local_stack.dart';

void main() {
  test('two devices move one pointer, and the other person is told', () async {
    final maya = await newAccount('maya');
    final dana = await newAccount('dana');
    final mayaId = maya.auth.currentUser!.id;
    final danaId = dana.auth.currentUser!.id;
    await maya.rpc<Object?>(
      'send_friend_request',
      params: {'p_recipient_id': danaId},
    );
    await dana.rpc<Object?>(
      'accept_friend_request',
      params: {'p_sender_id': mayaId},
    );
    final chatId = conversationId(mayaId, danaId);
    for (var i = 0; i < 3; i++) {
      await maya.rpc<Object?>(
        'send_message',
        params: {
          'p_id': const Uuid().v4(),
          'p_conversation_id': chatId,
          'p_recipient_id': danaId,
          'p_body': 'message $i',
        },
      );
    }

    Future<int> unread(SupabaseClient client) async {
      final chat = await client
          .from('conversations')
          .select('id, unread_count')
          .eq('id', chatId)
          .single();
      return chat['unread_count'] as int;
    }

    expect(await unread(dana), 3);
    expect(await unread(maya), 0);

    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    addTearDown(connectivity.dispose);
    final events = StreamIterator(
      watchPrivateBroadcast(
        maya,
        connectivity,
        topic: 'messages:$mayaId',
        event: 'messages_changed',
        rejoinDelay: const Duration(seconds: 1),
      ),
    );
    addTearDown(events.cancel);
    Future<void> next() async => expect(
      await events.moveNext().timeout(const Duration(seconds: 15)),
      isTrue,
    );
    // The first event says it is subscribed.
    await next();

    Future<int> markRead(int seq) => dana.rpc<int>(
      'mark_read',
      params: {'p_conversation_id': chatId, 'p_seq': seq},
    );

    // As from two devices at once: the lower one can't win.
    await Future.wait([markRead(2), markRead(1)]);
    await next();
    expect(await markRead(0), 2);
    expect(await unread(dana), 1);

    final pointers = await maya
        .from('read_pointers')
        .select('user_id, last_read_seq')
        .eq('conversation_id', chatId);
    expect(pointers, [
      {'user_id': danaId, 'last_read_seq': 2},
    ]);
  });
}
