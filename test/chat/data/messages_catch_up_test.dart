import 'dart:async';
import 'dart:convert';

import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/conversation_id.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/db/wipe.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:clock/clock.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, RealtimeClientOptions, SupabaseClient;

import '../../helpers/fake_realtime_server.dart';

const _me = '11111111-1111-1111-1111-111111111111';
const _peer = '22222222-2222-2222-2222-222222222222';
const _otherPeer = '33333333-3333-3333-3333-333333333333';

const Map<String, String> _names = {
  _me: 'Me',
  _peer: 'Maya',
  _otherPeer: 'Dana',
};

/// The two tables the catch-up reads, filtered, ordered and limited as
/// PostgREST does, and `send_message`.
class _Server {
  final conversations = <Map<String, dynamic>>[];
  final messages = <Map<String, dynamic>>[];

  /// The query of every read, by table.
  final reads = <(String, Map<String, String>)>[];

  bool offline = false;

  /// The signed-in account's read pointers, by conversation.
  final pointers = <String, int>{};

  /// The other participant's read pointers, by conversation.
  final peerPointers = <String, int>{};

  /// Every `mark_read` sent, as its sequence number.
  final marks = <int>[];

  /// Has `mark_read` answer with an error.
  bool refusing = false;

  /// Runs before `mark_read` is answered.
  Future<void> Function()? beforeMark;

  /// Lets this many reads through before the network goes.
  int? readsLeft;

  /// Runs before each read is answered.
  Future<void> Function()? beforeRead;

  /// Adds [count] messages from [sender] to the chat with [peerId].
  void receive(int count, {String peerId = _peer, String sender = _peer}) {
    for (var i = 0; i < count; i++) {
      _add(peerId, sender: sender);
    }
  }

  Map<String, dynamic> _add(
    String peerId, {
    required String sender,
    String? id,
    String? body,
  }) {
    final chatId = conversationId(_me, peerId);
    var chat = conversations.where((c) => c['id'] == chatId).firstOrNull;
    if (chat == null) {
      final ids = [_me, peerId]..sort();
      conversations.add(
        chat = {
          'id': chatId,
          'lower_user_id': ids.first,
          'higher_user_id': ids.last,
          'last_seq': 0,
          'lower': {
            'username': _names[ids.first]?.toLowerCase(),
            'display_name': _names[ids.first],
          },
          'higher': {
            'username': _names[ids.last]?.toLowerCase(),
            'display_name': _names[ids.last],
          },
        },
      );
    }
    final seq = chat['last_seq'] = (chat['last_seq'] as int) + 1;
    final message = {
      'id': id ?? '$chatId-$seq',
      'conversation_id': chatId,
      'sender_id': sender,
      'seq': seq,
      'body': body ?? '$seq',
      'created_at': '2026-03-01T12:00:00.000123+00:00',
    };
    messages.add(message);
    return message;
  }

  Future<Response> handle(Request request) async {
    if (offline) throw ClientException('offline');
    if (request.url.pathSegments.contains('auth')) {
      return Response('', 204, request: request);
    }
    final table = request.url.pathSegments.last;
    if (table == 'mark_read') {
      final mark = jsonDecode(request.body) as Map<String, dynamic>;
      final chatId = mark['p_conversation_id'] as String;
      final seq = mark['p_seq'] as int;
      marks.add(seq);
      await beforeMark?.call();
      if (refusing) {
        return Response(
          jsonEncode({'code': '42501', 'message': 'no'}),
          403,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }
      final pointer = pointers[chatId] ?? 0;
      return _json(request, pointers[chatId] = seq > pointer ? seq : pointer);
    }
    if (table == 'send_message') {
      final send = jsonDecode(request.body) as Map<String, dynamic>;
      // Sending an ID again answers with what is stored.
      return _json(
        request,
        messages.where((m) => m['id'] == send['p_id']).firstOrNull ??
            _add(
              send['p_recipient_id'] as String,
              sender: _me,
              id: send['p_id'] as String,
              body: send['p_body'] as String,
            ),
      );
    }
    if (readsLeft == 0) throw ClientException('offline');
    if (readsLeft != null) readsLeft = readsLeft! - 1;
    await beforeRead?.call();
    final query = request.url.queryParameters;
    reads.add((table, query));
    for (final chat in conversations) {
      chat['unread_count'] = messages
          .where(
            (m) =>
                m['conversation_id'] == chat['id'] &&
                m['sender_id'] != _me &&
                (m['seq'] as int) > (pointers[chat['id']] ?? 0),
          )
          .length;
      // Both participants' rows, as row level security allows.
      chat['read_pointers'] = [
        if (pointers[chat['id']] case final seq?)
          {'user_id': _me, 'last_read_seq': seq},
        if (peerPointers[chat['id']] case final seq?)
          {
            'user_id': chat['lower_user_id'] == _me
                ? chat['higher_user_id']
                : chat['lower_user_id'],
            'last_read_seq': seq,
          },
      ];
    }
    final rows = [...table == 'conversations' ? conversations : messages];
    for (final MapEntry(key: column, value: filter) in query.entries) {
      if (filter.startsWith('eq.')) {
        rows.retainWhere((row) => '${row[column]}' == filter.substring(3));
      } else if (filter.startsWith('lt.')) {
        final bound = int.parse(filter.substring(3));
        rows.retainWhere((row) => (row[column] as int) < bound);
      } else if (filter.startsWith('gt.')) {
        final bound = filter.substring(3);
        rows.retainWhere((row) {
          final value = row[column];
          return value is int
              ? value > int.parse(bound)
              : (value as String).compareTo(bound) > 0;
        });
      }
    }
    final [column, direction, ...] = query['order']!.split('.');
    rows.sort((a, b) {
      final order = Comparable.compare(
        a[column] as Comparable<Object>,
        b[column] as Comparable<Object>,
      );
      return direction == 'asc' ? order : -order;
    });
    return _json(request, rows.take(int.parse(query['limit']!)).toList());
  }

  Response _json(Request request, Object body) => Response(
    jsonEncode(body),
    200,
    request: request,
    headers: {'content-type': 'application/json'},
  );
}

String _session() {
  String part(Object json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return jsonEncode({
    'access_token':
        '${part({'alg': 'HS256'})}.${part({'exp': 4000000000})}.c2ln',
    'token_type': 'bearer',
    'refresh_token': 'refresh',
    'user': {
      'id': _me,
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T00:00:00Z',
    },
  });
}

void main() {
  const pageSize = MessagesRepository.pageSize;

  late _Server server;
  late SupabaseClient client;
  late ConnectivityRepository connectivity;
  late AppDatabase database;
  late MessagesRepository messages;

  setUp(() async {
    server = _Server();
    client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(server.handle),
    );
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    database = AppDatabase(NativeDatabase.memory());
    messages = MessagesRepository(client, connectivity, database);
    await client.auth.setInitialSession(_session());
  });

  tearDown(() async {
    await client.dispose();
    await connectivity.dispose();
    await database.close();
  });

  Future<List<ChatMessage>> chat([String peerId = _peer]) =>
      messages.watchMessages(peerId).first;

  Future<List<int?>> seqs([String peerId = _peer]) async => [
    for (final message in await chat(peerId)) message.seq,
  ];

  List<int> range(int from, int to) => [for (var i = from; i <= to; i++) i];

  group("the other person's read pointer", () {
    final chatId = conversationId(_me, _peer);

    Future<int> cached() => messages.watchPeerReadSeq(_peer).first;

    test('is zero until they have read anything', () async {
      expect(await cached(), 0);
      server.receive(3, sender: _me);
      // One's own pointer is not theirs.
      server.pointers[chatId] = 3;

      await messages.refresh();

      expect(await cached(), 0);
    });

    test('is cached, and moves with each refresh', () async {
      server
        ..receive(3, sender: _me)
        ..peerPointers[chatId] = 1;
      await messages.refresh();
      expect(await cached(), 1);

      final later = expectLater(
        messages.watchPeerReadSeq(_peer),
        emitsInOrder([1, 3]),
      );
      server.peerPointers[chatId] = 3;
      await messages.refresh();

      await later;
    });

    test('is never lowered by a late answer', () async {
      server
        ..receive(3, sender: _me)
        ..peerPointers[chatId] = 3;
      await messages.refresh();

      server.peerPointers[chatId] = 2;
      await messages.refresh();

      expect(await cached(), 3);
    });
  });

  group('refresh', () {
    test('downloads only the latest page of each chat at first', () async {
      server
        ..receive(pageSize + 10)
        ..receive(3, peerId: _otherPeer, sender: _otherPeer);

      await messages.refresh();

      expect(await seqs(), range(11, pageSize + 10));
      expect(await seqs(_otherPeer), [1, 2, 3]);
    });

    test('downloads everything new since, over several pages', () async {
      server.receive(2);
      await messages.refresh();
      server.receive(pageSize * 2 + 5);

      await messages.refresh();

      expect(await seqs(), range(1, pageSize * 2 + 7));
    });

    test('asks for no messages of a chat with nothing new', () async {
      server.receive(2);
      await messages.refresh();
      server.reads.clear();

      await messages.refresh();

      expect(server.reads.map((read) => read.$1), ['conversations']);
    });

    test('reads the conversations over several pages', () async {
      final peers = [
        for (var i = 0; i <= pageSize; i++)
          '44444444-4444-4444-4444-${'$i'.padLeft(12, '0')}',
      ];
      for (final peer in peers) {
        server.receive(1, peerId: peer, sender: peer);
      }

      await messages.refresh();

      for (final peer in peers) {
        expect(await seqs(peer), [1]);
      }
    });

    test('leaves no gap below a message sent before it', () async {
      server.receive(2);
      await messages.refresh();
      server.receive(3);
      await messages.send(_peer, 'mine');
      await messages.flush();
      expect(await seqs(), [1, 2, 6]);

      await messages.refresh();

      expect(await seqs(), range(1, 6));
    });

    test('leaves no gap above a message sent before the first', () async {
      await messages.send(_peer, 'mine');
      await messages.flush();
      server.receive(pageSize + 10);

      await messages.refresh();

      expect(await seqs(), range(1, pageSize + 11));
    });

    test('fetches nothing below a sent message older than the newest '
        'page', () async {
      server.receive(pageSize + 10);
      await messages.send(_peer, 'mine');
      await messages.flush();
      server.receive(pageSize + 10);

      await messages.refresh();

      expect(await seqs(), range(pageSize + 11, pageSize * 2 + 21));
    });

    test(
      'takes the newest page around a message sent before the first',
      () async {
        server.receive(10);
        await messages.send(_peer, 'mine');
        await messages.flush();

        await messages.refresh();

        expect(await seqs(), range(1, 11));
      },
    );

    test('carries on where an interrupted one stopped', () async {
      server.receive(1);
      await messages.refresh();
      server
        ..receive(pageSize * 2)
        // The conversations and one page.
        ..readsLeft = 2;

      await expectLater(messages.refresh(), throwsA(isA<NetworkException>()));
      expect(await seqs(), range(1, pageSize + 1));
      expect(connectivity.status, ConnectivityStatus.offline);

      server
        ..readsLeft = null
        ..reads.clear();
      await messages.refresh();

      expect(await seqs(), range(1, pageSize * 2 + 1));
      expect(server.reads.last.$2['seq'], 'gt.${pageSize + 1}');
    });

    test('drops the outbox entry of a message the server has', () async {
      server.offline = true;
      await messages.send(_peer, 'arrived, but the answer was lost');
      await messages.flush();
      final queued = (await chat()).single;
      server
        ..offline = false
        .._add(_peer, sender: _me, id: queued.id, body: queued.body);

      await messages.refresh();

      expect((await chat()).single.status, MessageStatus.sent);
      expect(await messages.unsentCount(), 0);
    });

    test('keeps nothing for an account that has signed out', () async {
      server
        ..receive(2)
        ..beforeRead = () async {
          if (server.reads.isNotEmpty) await client.auth.signOut();
        };

      await messages.refresh();

      expect(await database.select(database.messages).get(), isEmpty);
    });

    test('does nothing when signed out', () async {
      await client.auth.signOut();

      await messages.refresh();

      expect(server.reads, isEmpty);
    });

    test('updates a chat that is being watched', () async {
      server.receive(1);
      final lengths = messages.watchMessages(_peer).map((list) => list.length);
      final done = expectLater(lengths, emitsThrough(1));

      await messages.refresh();

      await done;
    });
  });

  group('unread count', () {
    Future<int> unread() async =>
        (await messages.watchChats().first)!.single.unreadCount;

    test('is the one the server has at each catch-up', () async {
      server.receive(3);
      await messages.refresh();
      expect(await unread(), 3);

      server.receive(2);
      await messages.refresh();
      expect(await unread(), 5);

      server.pointers[conversationId(_me, _peer)] = 5;
      await messages.refresh();
      expect(await unread(), 0);
    });
  });

  group('markRead', () {
    Future<int> unread() async =>
        (await messages.watchChats().first)!.single.unreadCount;

    setUp(() async {
      server.receive(3);
      await messages.refresh();
    });

    test('moves the pointer and drops the count', () async {
      await messages.markRead(_peer, 3);

      expect(server.marks, [3]);
      expect(server.pointers[conversationId(_me, _peer)], 3);
      expect(await unread(), 0);
    });

    test('still counts what is above the pointer', () async {
      await messages.markRead(_peer, 2);

      expect(await unread(), 1);
    });

    test('sends nothing that would not raise the pointer', () async {
      await messages.markRead(_peer, 0);
      await messages.markRead(_peer, 3);
      await messages.markRead(_peer, 3);
      await messages.markRead(_peer, 2);

      expect(server.marks, [3]);
    });

    test('sends one request for calls made while it is under way', () async {
      await Future.wait([
        messages.markRead(_peer, 3),
        messages.markRead(_peer, 3),
      ]);

      expect(server.marks, [3]);
    });

    test('sends nothing for a chat that is not cached', () async {
      await messages.markRead(_otherPeer, 3);

      expect(server.marks, isEmpty);
    });

    for (final (name, fail, recover) in [
      (
        'without a network',
        (_Server s) => s.offline = true,
        (_Server s) => s.offline = false,
      ),
      (
        'refused by the server',
        (_Server s) => s.refusing = true,
        (_Server s) => s.refusing = false,
      ),
    ]) {
      test('drops a failure $name, and sends it again', () async {
        fail(server);
        await messages.markRead(_peer, 3);
        expect(await unread(), 3);

        recover(server);
        await messages.markRead(_peer, 3);
        expect(server.pointers[conversationId(_me, _peer)], 3);
        expect(await unread(), 0);
      });
    }

    test('keeps nothing for an account that has signed out', () async {
      server.beforeMark = () => client.auth.signOut();

      await messages.markRead(_peer, 3);

      final chat = await database.select(database.conversations).getSingle();
      expect(chat.readSeq, 0);
    });
  });

  group('loadOlder', () {
    Future<ChatHistory> history([String peerId = _peer]) =>
        messages.watchHistory(peerId).first;

    test('fetches the page before the oldest, up to the first one', () async {
      server
        ..receive(pageSize * 2 + 10)
        ..receive(3, peerId: _otherPeer, sender: _otherPeer);
      await messages.refresh();

      await messages.loadOlder(_peer);

      expect(await seqs(), range(11, pageSize * 2 + 10));
      expect((await history()).hasOlder, isTrue);

      await messages.loadOlder(_peer);

      expect(await seqs(), range(1, pageSize * 2 + 10));
      expect((await history()).hasOlder, isFalse);
      expect(await seqs(_otherPeer), [1, 2, 3]);
    });

    test('asks for nothing once the first message is cached', () async {
      server.receive(3);
      await messages.refresh();
      server.reads.clear();

      await messages.loadOlder(_peer);

      expect(server.reads, isEmpty);
    });

    test('asks for nothing before the chat has been fetched', () async {
      server.receive(3);

      await messages.loadOlder(_peer);

      expect(server.reads, isEmpty);
    });

    test('reads the older pages from the cache offline', () async {
      server.receive(pageSize + 10);
      await messages.refresh();
      await messages.loadOlder(_peer);
      server.offline = true;

      final reopened = MessagesRepository(client, connectivity, database);
      final cached = await reopened.watchMessages(_peer).first;

      expect(cached.map((m) => m.seq), range(1, pageSize + 10));
    });

    test('fails offline, keeping what is cached', () async {
      server.receive(pageSize + 10);
      await messages.refresh();
      server.offline = true;

      await expectLater(
        messages.loadOlder(_peer),
        throwsA(isA<NetworkException>()),
      );

      expect(await seqs(), range(11, pageSize + 10));
      expect((await history()).hasOlder, isTrue);
    });

    // A message whose answer was lost, then buried before the first fetch.
    test('pages down from the newest block, past a message cached below '
        'it', () async {
      server
        ..receive(10)
        ..offline = true;
      await messages.send(_peer, 'mine');
      await messages.flush();
      final queued = (await chat()).single;
      server
        ..offline = false
        .._add(_peer, sender: _me, id: queued.id, body: queued.body)
        ..receive(pageSize + 10);
      await messages.refresh();
      await messages.flush();

      // The sent message, at 11, waits for the pages between.
      expect(await seqs(), range(22, pageSize + 21));
      expect(await messages.unsentCount(), 0);

      await messages.loadOlder(_peer);

      expect(await seqs(), range(1, pageSize + 21));
    });

    test('keeps nothing for an account that has signed out', () async {
      server.receive(pageSize + 10);
      await messages.refresh();
      server.beforeRead = () => client.auth.signOut();

      await messages.loadOlder(_peer);

      expect(
        await database.select(database.messages).get(),
        hasLength(pageSize),
      );
    });

    test('does nothing when signed out', () async {
      await client.auth.signOut();

      await messages.loadOlder(_peer);

      expect(server.reads, isEmpty);
    });
  });

  group('watchHistory', () {
    Future<ChatHistory> history() => messages.watchHistory(_peer).first;

    const unfetched = ChatHistory(fetched: false, hasOlder: false);
    const whole = ChatHistory(fetched: true, hasOlder: false);

    test('is unfetched before any refresh has finished', () async {
      expect(await history(), unfetched);
    });

    test('is fetched for a friend with no messages', () async {
      await messages.refresh();

      expect(await history(), whole);
    });

    test('is unfetched for a chat only written from here', () async {
      server.offline = true;
      await messages.send(_peer, 'mine');
      await messages.flush();

      expect(await history(), unfetched);
    });

    test('is fetched again once a first message is discarded', () async {
      await messages.refresh();
      server.offline = true;
      await messages.send(_peer, 'mine');
      await messages.flush();
      final done = expectLater(
        messages.watchHistory(_peer),
        emitsInOrder([unfetched, whole]),
      );
      await pumpEventQueue();

      await messages.discard((await chat()).single.id);

      await done;
    });

    test('is fetched with its page, though the refresh goes on', () async {
      server
        ..receive(pageSize + 10)
        // The conversations and one page.
        ..readsLeft = 2;

      await messages.refresh();

      expect(await history(), const ChatHistory(fetched: true, hasOlder: true));
    });

    test('emits the change that a refresh makes', () async {
      server.receive(1);
      final done = expectLater(
        messages.watchHistory(_peer),
        emitsInOrder([unfetched, whole]),
      );
      await pumpEventQueue();

      await messages.refresh();

      await done;
    });
  });

  group('watchChats', () {
    Future<List<ChatSummary>?> chats() => messages.watchChats().first;

    Future<void> queue(
      String body, {
      required DateTime at,
      String peerId = _peer,
      bool failed = false,
    }) => withClock(Clock.fixed(at), () async {
      server.offline = true;
      await messages.send(peerId, body);
      await messages.flush();
      server.offline = false;
      if (failed) {
        await (database.update(database.outboxMessages)
              ..where((row) => row.body.equals(body)))
            .write(const OutboxMessagesCompanion(failed: Value(true)));
      }
    });

    /// The server's messages are all from 2026-03-01T12:00.
    final before = DateTime.utc(2026, 2);
    final after = DateTime.utc(2026, 4);

    test('is null until a refresh has finished', () async {
      expect(await chats(), isNull);

      await messages.refresh();

      expect(await chats(), isEmpty);
    });

    test('is null again after a wipe', () async {
      await messages.refresh();

      await database.wipe();

      expect(await chats(), isNull);
    });

    test('stays null when a refresh is interrupted', () async {
      server
        ..receive(1)
        ..readsLeft = 1;

      await expectLater(messages.refresh(), throwsA(isA<NetworkException>()));

      expect(await chats(), isNull);
    });

    test('lists what is queued before any refresh has finished', () async {
      await queue('hello', at: after);

      final chat = (await chats())!.single;

      expect(chat.peerId, _peer);
      expect(chat.peerName, isNull);
      expect(chat.lastMessage.body, 'hello');
      expect(chat.lastMessage.status, MessageStatus.pending);
      expect(chat.lastMessage.createdAt.isAtSameMomentAs(after), isTrue);
    });

    test('names each partner and previews their newest message', () async {
      server
        ..receive(2)
        ..receive(1, peerId: _otherPeer, sender: _otherPeer);

      await messages.refresh();

      expect(
        {for (final c in (await chats())!) c.peerName: c.lastMessage.seq},
        {'Maya': 2, 'Dana': 1},
      );
    });

    test('names a chat that was first written from here', () async {
      await queue('hello', at: after);
      server.receive(1);

      await messages.refresh();

      expect((await chats())!.single.peerName, 'Maya');
    });

    test('keeps the name of a chat the server sends without one', () async {
      server.receive(1);
      await messages.refresh();
      server.conversations.single
        ..remove('lower')
        ..remove('higher');

      await messages.refresh();

      expect((await chats())!.single.peerName, 'Maya');
    });

    test('takes a name that changed on the server', () async {
      server.receive(1);
      await messages.refresh();
      final ids = [_me, _peer]..sort();
      final side = ids.first == _peer ? 'lower' : 'higher';
      server.conversations.single[side] = {'display_name': 'Maya L'};

      await messages.refresh();

      expect((await chats())!.single.peerName, 'Maya L');
    });

    test('emits nothing for a refresh that brings nothing new', () async {
      server
        ..receive(1)
        ..receive(1, peerId: _otherPeer, sender: _otherPeer);
      await messages.refresh();
      var emissions = 0;
      final subscription = messages.watchChats().listen((_) => emissions++);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(emissions, 1);

      await messages.refresh();
      await pumpEventQueue();

      expect(emissions, 1);
    });

    test('takes the name given with the first message', () async {
      server.offline = true;

      await messages.send(_peer, 'hello', peerName: 'Maya L');

      expect((await chats())!.single.peerName, 'Maya L');
      expect((await messages.watchPeer(_peer).first).name, 'Maya L');
    });

    test('keeps the username given with the first message', () async {
      server.offline = true;

      await messages.send(_peer, 'hello', peerUsername: 'maya_l');

      expect((await messages.watchPeer(_peer).first).username, 'maya_l');
    });

    test("caches the partner's username", () async {
      server.receive(1);

      await messages.refresh();

      expect((await messages.watchPeer(_peer).first).username, 'maya');
    });

    test('fills in the username of a chat cached without one', () async {
      server.receive(1);
      await messages.refresh();
      await database
          .update(database.conversations)
          .write(const ConversationsCompanion(peerUsername: Value(null)));

      await messages.refresh();

      expect((await messages.watchPeer(_peer).first).username, 'maya');
    });

    test('keeps the username of a chat the server sends without one', () async {
      server.receive(1);
      await messages.refresh();
      server.conversations.single
        ..remove('lower')
        ..remove('higher');

      await messages.refresh();

      expect((await messages.watchPeer(_peer).first).username, 'maya');
    });

    test('has nothing on a partner never heard of', () async {
      expect(await messages.watchPeer(_peer).first, (
        name: null,
        username: null,
      ));
    });

    test('lists the chat with the newest message first', () async {
      server.receive(1);
      await messages.refresh();
      await queue('old', at: before, peerId: _otherPeer);

      expect((await chats())!.map((c) => c.peerId), [_peer, _otherPeer]);

      await queue('new', at: after, peerId: _otherPeer);

      expect((await chats())!.map((c) => c.peerId), [_otherPeer, _peer]);
    });

    test('puts a pending message after the stored ones, whatever the clock '
        'says', () async {
      server.receive(1);
      await messages.refresh();

      await queue('queued', at: before);

      expect((await chats())!.single.lastMessage.body, 'queued');
    });

    test('previews a failed message written after the newest stored '
        'one', () async {
      server.receive(1);
      await messages.refresh();

      await queue('rejected', at: after, failed: true);

      final last = (await chats())!.single.lastMessage;
      expect(last.body, 'rejected');
      expect(last.status, MessageStatus.failed);
    });

    test('passes over a failed message older than the newest stored '
        'one', () async {
      server.receive(1);
      await messages.refresh();

      await queue('rejected', at: before, failed: true);

      expect((await chats())!.single.lastMessage.body, '1');
    });

    test('leaves out a chat whose only message was discarded', () async {
      await messages.refresh();
      await queue('hello', at: after);

      await messages.discard((await chats())!.single.lastMessage.id);

      expect(await chats(), isEmpty);
    });

    test('emits a chat as it arrives', () async {
      server.receive(1);
      final lengths = messages.watchChats().map((list) => list?.length);
      final done = expectLater(lengths, emitsThrough(1));

      await messages.refresh();

      await done;
    });

    test('is empty when signed out', () async {
      await client.auth.signOut();

      expect(await chats(), isEmpty);
      expect((await messages.watchPeer(_peer).first).name, isNull);
    });

    test('has everything checked again for a refresh asked during '
        'another', () async {
      server.receive(1);
      final gate = Completer<void>();
      server.beforeRead = () => gate.future;
      final first = messages.refresh();
      final second = messages.refresh();

      gate.complete();
      await Future.wait([first, second]);

      final asked = server.reads.where((r) => r.$1 == 'conversations');
      expect(asked, hasLength(2));
      expect(await seqs(), [1]);
    });
  });

  group('watchRemoteChanges', () {
    test('reports the join and each change on the messages topic', () {
      final realtime = FakeRealtimeServer();

      fakeAsync((async) {
        final client = SupabaseClient(
          'http://localhost:54321',
          'key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          realtimeClientOptions: RealtimeClientOptions(
            transport: realtime.connect,
          ),
        );
        unawaited(client.auth.setInitialSession(_session()));
        async.flushMicrotasks();
        var events = 0;
        final subscription = MessagesRepository(
          client,
          connectivity,
          database,
        ).watchRemoteChanges().listen((_) => events++);
        async.flushMicrotasks();

        expect(events, 1);
        expect(realtime.topic, 'realtime:messages:$_me');

        realtime.broadcast('messages_changed');
        async.flushMicrotasks();

        expect(events, 2);

        unawaited(subscription.cancel());
        unawaited(client.dispose());
        async.flushMicrotasks();
      });
    });

    test('is empty when signed out', () async {
      await client.auth.signOut();

      expect(await messages.watchRemoteChanges().isEmpty, isTrue);
    });
  });
}
