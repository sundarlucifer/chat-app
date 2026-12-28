// Concurrent sends against the local Supabase stack, which need concurrent
// connections that pgTAP does not have. Not part of `flutter test`; run it
// with `./tool/integration_test.sh`.
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgrestException, SupabaseClient;
import 'package:uuid/uuid.dart';

import 'local_stack.dart';

/// Enough rounds that unserialized first messages would cross at least once.
const _rounds = 10;

/// Q69, as in the `send_message` migration.
const _namespace = '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90';

String _conversationId(SupabaseClient first, SupabaseClient second) {
  final ids = [first.auth.currentUser!.id, second.auth.currentUser!.id]..sort();
  return const Uuid().v5(_namespace, ids.join(':'));
}

Future<Map<String, dynamic>> _send(
  SupabaseClient from,
  SupabaseClient to, {
  String? id,
}) => from.rpc<Map<String, dynamic>>(
  'send_message',
  params: {
    'p_id': id ?? const Uuid().v4(),
    'p_conversation_id': _conversationId(from, to),
    'p_recipient_id': to.auth.currentUser!.id,
    'p_body': 'hello',
  },
);

Future<(SupabaseClient, SupabaseClient)> _friends() async {
  final first = await newAccount('one');
  final second = await newAccount('two');
  await first.rpc<Object?>(
    'send_friend_request',
    params: {'p_recipient_id': second.auth.currentUser!.id},
  );
  await second.rpc<Object?>(
    'accept_friend_request',
    params: {'p_sender_id': first.auth.currentUser!.id},
  );
  return (first, second);
}

Future<List<int>> _sequence(SupabaseClient reader) async {
  final rows = await reader
      .from('messages')
      .select('seq')
      .order('seq', ascending: true);
  return [for (final row in rows) row['seq'] as int];
}

List<int> _upTo(int last) => [for (var seq = 1; seq <= last; seq++) seq];

void main() {
  test('simultaneous first messages create one conversation', () async {
    for (var round = 0; round < _rounds; round++) {
      final (first, second) = await _friends();

      final sent = await Future.wait([
        _send(first, second),
        _send(second, first),
      ]);

      expect(
        sent.map((message) => message['seq']),
        unorderedEquals([1, 2]),
        reason: '$round',
      );
      expect(await first.from('conversations').select(), hasLength(1));
    }
  });

  test('concurrent sends get consecutive, commit-ordered numbers', () async {
    final (first, second) = await _friends();
    var sending = true;
    final snapshots = <List<int>>[];
    Future<void> watch() async {
      while (sending) {
        snapshots.add(await _sequence(second));
      }
    }

    final watching = watch();
    await Future.wait([
      for (var i = 0; i < 20; i++) ...[
        _send(first, second),
        _send(second, first),
      ],
    ]);
    sending = false;
    await watching;

    expect(await _sequence(first), _upTo(40));
    // A number that committed after a higher one would leave a gap in a read.
    for (final snapshot in snapshots) {
      expect(snapshot, _upTo(snapshot.length));
    }
  });

  test('simultaneous repeats of one send store one message', () async {
    final (first, second) = await _friends();
    final id = const Uuid().v4();

    final replies = await Future.wait([
      for (var i = 0; i < 5; i++) _send(first, second, id: id),
    ]);

    expect(replies.map((message) => message['seq']).toSet(), {1});
    expect(await _sequence(second), [1]);
  });

  test('the rejections carry their error codes', () async {
    final (first, second) = await _friends();
    Matcher rejectedWith(String code) =>
        throwsA(isA<PostgrestException>().having((e) => e.code, 'code', code));

    await expectLater(
      first.rpc<Object?>(
        'send_message',
        params: {
          'p_id': const Uuid().v4(),
          'p_conversation_id': _conversationId(first, second),
          'p_recipient_id': second.auth.currentUser!.id,
          'p_body': '  ',
        },
      ),
      rejectedWith('CH002'),
    );
    await first.rpc<Object?>(
      'unfriend',
      params: {'p_user_id': second.auth.currentUser!.id},
    );
    await expectLater(_send(first, second), rejectedWith('CH001'));
  });
}
