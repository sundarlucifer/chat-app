import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/conversation_id.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient;

const _me = '11111111-1111-1111-1111-111111111111';
const _peer = '22222222-2222-2222-2222-222222222222';
const _otherPeer = '33333333-3333-3333-3333-333333333333';

typedef _Send = Map<String, dynamic>;

/// `send_message` and the token endpoint, with the server's idempotency.
class _Server {
  /// Every `send_message` call, in order of arrival.
  final calls = <_Send>[];

  /// The stored rows by message ID.
  final stored = <String, Map<String, dynamic>>{};

  /// Answers the next calls instead of storing them, first one first.
  final script = <Future<Response> Function(Request, _Send)>[];

  /// While set, no call reaches the server or is recorded.
  bool offline = false;

  int refreshes = 0;
  bool rejectRefresh = false;

  List<String> get bodies => [
    for (final call in calls) call['p_body'] as String,
  ];

  Future<Response> handle(Request request) async {
    if (request.url.path.endsWith('/token')) {
      refreshes++;
      return rejectRefresh
          ? _json(request, {
              'code': 'refresh_token_not_found',
              'message': 'no',
            }, 400)
          : _json(request, _session(_me, exp: 4000000000));
    }
    if (!request.url.path.endsWith('/rpc/send_message')) {
      return _json(request, <String, dynamic>{}, 404);
    }
    if (offline) throw ClientException('offline');
    final send = jsonDecode(request.body) as _Send;
    calls.add(send);
    if (script.isNotEmpty) return await script.removeAt(0)(request, send);
    return accept(request, send);
  }

  Response accept(Request request, _Send send) => _json(request, store(send));

  Map<String, dynamic> store(_Send send) => stored.putIfAbsent(
    send['p_id'] as String,
    () => {
      'id': send['p_id'],
      'conversation_id': send['p_conversation_id'],
      'sender_id': _me,
      'seq': stored.length + 1,
      'body': send['p_body'],
      'created_at': '2026-03-01T12:00:00.000123+00:00',
    },
  );
}

Response _json(Request request, Object body, [int status = 200]) => Response(
  jsonEncode(body),
  status,
  request: request,
  headers: {'content-type': 'application/json'},
);

Future<Response> Function(Request, _Send) _error(int status, String code) =>
    (request, _) async =>
        _json(request, {'code': code, 'message': 'no'}, status);

Map<String, dynamic> _session(String userId, {required int exp}) {
  String part(Object json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return {
    'access_token': '${part({'alg': 'HS256'})}.${part({'exp': exp})}.c2ln',
    'token_type': 'bearer',
    'refresh_token': 'refresh',
    'user': {
      'id': userId,
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T00:00:00Z',
    },
  };
}

void main() {
  late _Server server;
  late SupabaseClient client;
  late ConnectivityRepository connectivity;
  late AppDatabase database;
  late MessagesRepository messages;

  SupabaseClient newClient() => SupabaseClient(
    'http://localhost:54321',
    'key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient(server.handle),
  );

  Future<void> signIn({String userId = _me, int exp = 4000000000}) async {
    await client.auth.setInitialSession(jsonEncode(_session(userId, exp: exp)));
  }

  setUp(() async {
    server = _Server();
    client = newClient();
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    database = AppDatabase(NativeDatabase.memory());
    messages = MessagesRepository(client, connectivity, database);
    await signIn();
  });

  tearDown(() async {
    await client.dispose();
    await connectivity.dispose();
    await database.close();
  });

  Future<List<ChatMessage>> chat([String peerId = _peer]) =>
      messages.watchMessages(peerId).first;

  Future<List<(String, MessageStatus)>> statuses([
    String peerId = _peer,
  ]) async => [for (final m in await chat(peerId)) (m.body, m.status)];

  /// Queues without sending: the network is down for the send's own flush.
  Future<void> queue(String body, {String peerId = _peer}) async {
    server.offline = true;
    await messages.send(peerId, body);
    await messages.flush();
    server.offline = false;
  }

  group('send', () {
    test(
      'shows the message as pending, then sent with the server time',
      () async {
        final response = Completer<void>();
        server.script.add((request, send) async {
          await response.future;
          return server.accept(request, send);
        });

        await messages.send(_peer, 'hello');

        final pending = (await chat()).single;
        expect(pending.status, MessageStatus.pending);
        expect(pending.senderId, _me);
        expect(pending.conversationId, conversationId(_me, _peer));
        expect(pending.sentAt, isNull);
        expect(pending.seq, isNull);

        response.complete();
        await messages.flush();

        final sent = (await chat()).single;
        expect(sent.id, pending.id);
        expect(sent.status, MessageStatus.sent);
        expect(sent.seq, 1);
        expect(
          sent.sentAt!.isAtSameMomentAs(
            DateTime.utc(2026, 3, 1, 12, 0, 0, 0, 123),
          ),
          isTrue,
        );
      },
    );

    test('calls send_message with the IDs the server expects', () async {
      await messages.send(_peer, 'hello');
      await messages.flush();

      final call = server.calls.single;
      expect(call['p_recipient_id'], _peer);
      expect(call['p_conversation_id'], conversationId(_me, _peer));
      expect(call['p_id'], (await chat()).single.id);
      expect(call['p_body'], 'hello');
      final conversation = await database
          .select(database.conversations)
          .getSingle();
      expect(conversation.peerId, _peer);
    });

    test('trims the body and strips what the server cannot store', () async {
      await messages.send(_peer, '  a\u0000b\uD800c \u{1F600}\n');
      await messages.flush();

      expect(server.bodies, ['abc \u{1F600}']);
    });

    test('ignores a body that is empty once cleaned', () async {
      await messages.send(_peer, ' \u0000 \n');
      await messages.flush();

      expect(await chat(), isEmpty);
      expect(server.calls, isEmpty);
    });

    test('counts the limit in code points', () async {
      final longest = '\u{1F600}' * MessagesRepository.maxBodyLength;

      await messages.send(_peer, longest);
      await messages.flush();

      expect(server.bodies, [longest]);
      await expectLater(
        messages.send(_peer, '${longest}a'),
        throwsArgumentError,
      );
    });

    test('keeps nothing when signed out', () async {
      await client.auth.signOut();

      await expectLater(messages.send(_peer, 'hello'), throwsStateError);
      expect(await database.select(database.outboxMessages).get(), isEmpty);
    });
  });

  group('flush', () {
    test('sends a chat one at a time, oldest first', () async {
      await queue('one');
      await queue('two');
      await queue('three');
      var inFlight = 0;
      var most = 0;
      Future<Response> slow(Request request, _Send send) async {
        most = ++inFlight > most ? inFlight : most;
        await pumpEventQueue();
        inFlight--;
        return server.accept(request, send);
      }

      server.script.addAll([slow, slow, slow]);

      await Future.wait([messages.flush(), messages.flush()]);

      expect(server.bodies, ['one', 'two', 'three']);
      expect(most, 1);
      expect(await statuses(), [
        ('one', MessageStatus.sent),
        ('two', MessageStatus.sent),
        ('three', MessageStatus.sent),
      ]);
    });

    test('a chat does not wait for another', () async {
      final response = Completer<void>();
      server.script.add((request, send) async {
        await response.future;
        return server.accept(request, send);
      });
      await messages.send(_peer, 'slow');
      while (server.calls.isEmpty) {
        await pumpEventQueue();
      }

      await messages.send(_otherPeer, 'quick');
      while ((await statuses(_otherPeer)).single.$2 != MessageStatus.sent) {
        await pumpEventQueue();
      }

      expect((await statuses()).single.$2, MessageStatus.pending);
      response.complete();
      await messages.flush();
    });

    test('keeps unsent messages at the bottom, in write order', () async {
      await messages.send(_peer, 'sent');
      await messages.flush();
      await queue('first');
      await queue('second');

      expect(await statuses(), [
        ('sent', MessageStatus.sent),
        ('first', MessageStatus.pending),
        ('second', MessageStatus.pending),
      ]);
    });

    final transient = <String, Future<Response> Function(Request, _Send)>{
      'a network error': (_, _) => throw ClientException('offline'),
      'a server error': _error(500, 'XX000'),
      'a gateway error': (request, _) async =>
          Response('<html>', 502, request: request),
      'an unknown rejection': _error(400, '22023'),
      'a reused message ID': _error(409, '23505'),
      'an unreadable answer': (request, _) async =>
          Response('<html>', 200, request: request),
    };
    for (final MapEntry(key: name, value: answer) in transient.entries) {
      test('$name leaves the chat pending, in order', () async {
        await queue('one');
        await queue('two');
        server.script.add(answer);

        await messages.flush();

        expect(server.bodies, ['one']);
        expect(await statuses(), [
          ('one', MessageStatus.pending),
          ('two', MessageStatus.pending),
        ]);

        await messages.flush();

        expect(server.bodies, ['one', 'one', 'two']);
        expect((await statuses()).map((s) => s.$2), [
          MessageStatus.sent,
          MessageStatus.sent,
        ]);
      });
    }

    test('a timeout leaves the message pending', () async {
      await queue('one');
      server.script.add((_, _) => Completer<Response>().future);

      fakeAsync((async) {
        var done = false;
        unawaited(messages.flush().then((_) => done = true));
        for (var i = 0; i < 5; i++) {
          async.elapse(MessagesRepository.requestTimeout);
        }
        expect(server.calls, hasLength(1));
        expect(done, isTrue);
      });

      expect(await statuses(), [('one', MessageStatus.pending)]);
    });

    for (final code in ['CH001', 'CH002']) {
      test('$code marks the message failed for good, and goes on', () async {
        await queue('one');
        await queue('two');
        server.script.add(_error(400, code));

        await messages.flush();
        await messages.flush();

        expect(server.bodies, ['one', 'two']);
        // A failed message stays with the unsent ones.
        expect(await statuses(), [
          ('two', MessageStatus.sent),
          ('one', MessageStatus.failed),
        ]);
      });
    }

    test('a lost response and a retry give one message', () async {
      server.script.add((_, send) {
        server.store(send);
        throw ClientException('connection lost');
      });

      await messages.send(_peer, 'hello');
      await messages.flush();
      await messages.flush();

      expect(server.stored, hasLength(1));
      expect(server.calls.map((c) => c['p_id']).toSet(), hasLength(1));
      expect(await statuses(), [('hello', MessageStatus.sent)]);
    });

    test('shows one message when it was stored by other means', () async {
      await queue('hello');
      final row = await database.select(database.outboxMessages).getSingle();
      await database
          .into(database.messages)
          .insert(
            MessagesCompanion.insert(
              ownerId: _me,
              id: row.id,
              conversationId: row.conversationId,
              senderId: _me,
              seq: 1,
              body: 'hello',
              createdAtMicros: 1,
            ),
          );

      expect(await statuses(), [('hello', MessageStatus.sent)]);
    });

    test('refreshes an expired session before sending', () async {
      await queue('one');
      await signIn(exp: 0);

      await messages.flush();

      expect(server.refreshes, 1);
      expect(await statuses(), [('one', MessageStatus.sent)]);
    });

    for (final code in ['PGRST301', 'PGRST303']) {
      test('on $code refreshes the session and retries', () async {
        await queue('one');
        server.script.add(_error(401, code));

        await messages.flush();

        expect(server.refreshes, 1);
        expect(server.bodies, ['one', 'one']);
        expect(await statuses(), [('one', MessageStatus.sent)]);
      });
    }

    test('a rejected refresh keeps the outbox for the next login', () async {
      await queue('one');
      server.rejectRefresh = true;
      await signIn(exp: 0);

      await messages.flush();

      expect(client.auth.currentUser, isNull);
      expect(server.calls, isEmpty);
      expect(
        await database.select(database.outboxMessages).get(),
        hasLength(1),
      );

      await signIn();
      await messages.flush();

      expect(await statuses(), [('one', MessageStatus.sent)]);
    });

    test("never sends or shows another account's messages", () async {
      await queue('mine');
      await signIn(userId: _otherPeer);

      await messages.flush();

      expect(server.calls, isEmpty);
      expect(await chat(), isEmpty);
    });

    test('does not write to a database wiped by logout', () async {
      final response = Completer<void>();
      server.script.add((request, send) async {
        await response.future;
        return server.accept(request, send);
      });
      await messages.send(_peer, 'hello');
      while (server.calls.isEmpty) {
        await pumpEventQueue();
      }

      await client.auth.signOut();
      response.complete();
      await messages.flush();
      await pumpEventQueue();

      expect(await database.select(database.messages).get(), isEmpty);
    });
  });

  group('watchMessages beside an open friends stream', () {
    final lists = <FriendLists?>[];
    final updates = <List<MessageStatus>>[];
    final subscriptions = <StreamSubscription<void>>[];

    Future<void> openFriends() async {
      subscriptions.add(
        FriendsRepository(
          client,
          connectivity,
          database,
        ).watchLists().listen(lists.add),
      );
      await pumpEventQueue();
    }

    Future<void> openChat() async {
      subscriptions.add(
        messages
            .watchMessages(_peer)
            .listen((all) => updates.add([for (final m in all) m.status])),
      );
      await pumpEventQueue();
    }

    setUp(() {
      lists.clear();
      updates.clear();
    });

    tearDown(() async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
      subscriptions.clear();
    });

    test('still emits each change to the chat', () async {
      await openFriends();
      await openChat();
      final response = Completer<void>();
      server.script.add((request, send) async {
        await response.future;
        return server.accept(request, send);
      });

      await messages.send(_peer, 'hi');
      await pumpEventQueue();

      expect(updates.last, [MessageStatus.pending]);
      response.complete();
      await messages.flush();
      await pumpEventQueue();
      expect(updates.last, [MessageStatus.sent]);
    });

    test('leaves the friends stream its own changes', () async {
      await openChat();
      await openFriends();
      expect(lists, [isNull]);

      await database
          .into(database.friendsSyncs)
          .insert(FriendsSyncsCompanion.insert(ownerId: _me));
      await pumpEventQueue();

      expect(lists.last, isNotNull);
    });
  });

  group('unsentCount', () {
    test('counts pending and failed messages, not sent ones', () async {
      await queue('one');
      await messages.flush();
      await queue('two');
      await queue('three');
      await (database.update(database.outboxMessages)
            ..where((row) => row.body.equals('three')))
          .write(const OutboxMessagesCompanion(failed: Value(true)));

      expect(await messages.unsentCount(), 2);
    });

    test("leaves out another account's messages", () async {
      await queue('mine');
      final row = await database.select(database.outboxMessages).getSingle();
      await database
          .into(database.outboxMessages)
          .insert(
            OutboxMessagesCompanion.insert(
              ownerId: 'someone else',
              id: 'theirs',
              conversationId: row.conversationId,
              body: 'theirs',
              createdAtMicros: 1,
            ),
          );

      expect(await messages.unsentCount(), 1);
    });

    test('is zero with nothing queued', () async {
      expect(await messages.unsentCount(), 0);
    });
  });

  group('discard', () {
    test('drops an unsent message so that it is not sent', () async {
      await queue('one');
      await queue('two');

      await messages.discard((await chat()).first.id);
      await messages.flush();

      expect(server.bodies, ['two']);
      expect(await statuses(), [('two', MessageStatus.sent)]);
    });
  });

  test('queued messages survive a restart and send in write order', () async {
    final folder = await Directory.systemTemp.createTemp('outbox');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/db.sqlite');
    await database.close();
    database = AppDatabase(NativeDatabase(file));
    messages = MessagesRepository(client, connectivity, database);
    await queue('one');
    await queue('two');

    await database.close();
    database = AppDatabase(NativeDatabase(file));
    messages = MessagesRepository(client, connectivity, database);
    await messages.flush();

    expect(server.bodies, ['one', 'two']);
  });
}
