import 'dart:async';
import 'dart:convert';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/fake_realtime_server.dart';

void main() {
  late Request sent;
  late List<Request> log;
  late Future<Response> Function(Request) respond;
  late FriendsRepository friends;
  late SupabaseClient client;
  late ConnectivityRepository connectivity;
  late AppDatabase database;

  Response rows(Request request, String relation, {bool found = true}) =>
      Response(
        jsonEncode([
          {
            'relation': relation,
            'id': found ? 'id-1' : null,
            'username': found ? 'dana_k' : null,
            'display_name': found ? 'Dana Kim' : null,
          },
        ]),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );

  setUp(() {
    log = [];
    client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) {
        sent = request;
        log.add(request);
        return respond(request);
      }),
    );
    addTearDown(client.dispose);
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    addTearDown(connectivity.dispose);
    database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    friends = FriendsRepository(client, connectivity, database);
  });

  test('asks search_user for the username', () async {
    respond = (request) async => rows(request, 'none');

    await friends.search('dana_k');

    expect(sent.url.path, '/rest/v1/rpc/search_user');
    expect(jsonDecode(sent.body), {'p_username': 'dana_k'});
  });

  for (final (name, relation) in const [
    ('none', FriendRelation.none),
    ('self', FriendRelation.self),
    ('friends', FriendRelation.friends),
    ('outgoing', FriendRelation.outgoing),
    ('incoming', FriendRelation.incoming),
  ]) {
    test('maps the $name relation', () async {
      respond = (request) async => rows(request, name);

      expect(
        await friends.search('dana_k'),
        FoundUser(
          id: 'id-1',
          username: 'dana_k',
          displayName: 'Dana Kim',
          relation: relation,
        ),
      );
    });
  }

  test('is null when there is no such user', () async {
    respond = (request) async => rows(request, 'not_found', found: false);

    expect(await friends.search('nobody'), isNull);
  });

  test('throws NetworkException when the server is unreachable', () async {
    respond = (_) async => throw ClientException('down');

    await expectLater(
      friends.search('dana_k'),
      throwsA(isA<NetworkException>()),
    );
  });

  test('throws ServerException when the request is refused', () async {
    respond = (request) async => Response(
      jsonEncode({'message': 'refused', 'code': '42501'}),
      403,
      request: request,
      headers: {'content-type': 'application/json'},
    );

    await expectLater(
      friends.search('dana_k'),
      throwsA(isA<ServerException>()),
    );
  });

  group('with an expired access token', () {
    String segment(Map<String, Object> json) =>
        base64Url.encode(utf8.encode(jsonEncode(json)));

    setUp(
      () => client.auth.setInitialSession(
        jsonEncode({
          'access_token':
              '${segment({'alg': 'HS256'})}.${segment({'exp': 0})}.c2ln',
          'token_type': 'bearer',
          'refresh_token': 'refresh',
          'user': {
            'id': 'user-1',
            'aud': 'authenticated',
            'app_metadata': <String, Object>{},
            'user_metadata': <String, Object>{},
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      ),
    );

    test('a refresh that cannot reach the server is a network error', () {
      respond = (request) async => throw ClientException('down', request.url);

      fakeAsync((async) {
        Object? error;
        unawaited(
          friends
              .search('dana_k')
              .then<void>((_) {}, onError: (Object e) => error = e),
        );

        async.elapse(FriendsRepository.requestTimeout);

        expect(error, isA<NetworkException>());
        expect(connectivity.status, ConnectivityStatus.offline);
      });
    });

    test('a refused refresh is a server error', () async {
      respond = (request) async => Response(
        jsonEncode({'error_code': 'refresh_token_not_found', 'msg': 'no'}),
        400,
        request: request,
        headers: {'content-type': 'application/json'},
      );

      await expectLater(
        friends.search('dana_k'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('friend lists', () {
    const me = 'user-1';

    Map<String, Object> person(String id, String name) => {
      'id': id,
      'username': '${id}_name',
      'display_name': name,
    };

    Map<String, Object> request(
      String sender,
      String recipient,
      String createdAt,
    ) => {
      'sender_id': sender,
      'recipient_id': recipient,
      'created_at': createdAt,
      'sender': person(sender, 'Name $sender'),
      'recipient': person(recipient, 'Name $recipient'),
    };

    Map<String, Object> friendship(String other, String name) => {
      'lower_user_id': me,
      'higher_user_id': other,
      'lower': person(me, 'Me'),
      'higher': person(other, name),
    };

    FriendUser user(String id, [String? name]) => FriendUser(
      id: id,
      username: '${id}_name',
      displayName: name ?? 'Name $id',
    );

    void serve({
      List<Object> requests = const [],
      List<Object> friendships = const [],
      Future<void> Function()? before,
    }) => respond = (sentRequest) async {
      await before?.call();
      return Response(
        jsonEncode(
          sentRequest.url.path.endsWith('/friend_requests')
              ? requests
              : friendships,
        ),
        200,
        request: sentRequest,
        headers: {'content-type': 'application/json'},
      );
    };

    Future<void> signIn([String userId = me]) => client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'access',
        'token_type': 'bearer',
        'refresh_token': 'refresh',
        'user': {
          'id': userId,
          'aud': 'authenticated',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );

    setUp(signIn);

    test(
      'a refresh asked for during a fetch joins it and fetches again',
      () async {
        final gate = Completer<void>();
        serve(before: () => gate.future);

        final first = friends.refresh();
        final second = friends.refresh();
        final third = friends.refresh();
        gate.complete();
        await Future.wait([first, second, third]);

        expect(log, hasLength(4));
        await friends.refresh();
        expect(log, hasLength(6));
      },
    );

    test('a failed fetch does not block the next one', () async {
      respond = (_) async => throw ClientException('down');
      await expectLater(friends.refresh(), throwsA(isA<NetworkException>()));
      serve();

      await friends.refresh();

      expect(await friends.watchLists().first, const FriendLists());
    });

    test('are null until first fetched', () async {
      expect(await friends.watchLists().first, isNull);
    });

    test('are empty, not null, after fetching nothing', () async {
      serve();

      await friends.refresh();

      expect(await friends.watchLists().first, const FriendLists());
    });

    test('splits requests by direction, newest first', () async {
      serve(
        requests: [
          request('a', me, '2026-01-01T10:00:00.000001+00:00'),
          request('b', me, '2026-01-01T10:00:00.000002+00:00'),
          request(me, 'c', '2026-01-01T09:00:00+00:00'),
          request(me, 'd', '2026-01-02T09:00:00+00:00'),
        ],
      );

      await friends.refresh();

      final lists = await friends.watchLists().first;
      expect(lists!.incoming, [user('b'), user('a')]);
      expect(lists.outgoing, [user('d'), user('c')]);
      expect(lists.friends, isEmpty);
    });

    test('sorts friends A-Z by display name, ignoring case', () async {
      serve(
        friendships: [
          friendship('z', 'zoe'),
          friendship('b', 'Bob'),
          friendship('a', 'amy'),
        ],
      );

      await friends.refresh();

      final lists = await friends.watchLists().first;
      expect(lists!.friends, [
        user('a', 'amy'),
        user('b', 'Bob'),
        user('z', 'zoe'),
      ]);
    });

    test('takes the friend from either side of the pair', () async {
      serve(
        friendships: [
          {
            'lower_user_id': 'a',
            'higher_user_id': me,
            'lower': person('a', 'Amy'),
            'higher': person(me, 'Me'),
          },
        ],
      );

      await friends.refresh();

      final lists = await friends.watchLists().first;
      expect(lists!.friends, [user('a', 'Amy')]);
    });

    test('a later fetch replaces the cache and updates watchers', () async {
      serve(friendships: [friendship('a', 'Amy')]);
      await friends.refresh();
      final lists = StreamIterator(friends.watchLists());
      addTearDown(lists.cancel);
      expect(await lists.moveNext(), isTrue);

      serve(friendships: [friendship('b', 'Bob')]);
      await friends.refresh();

      expect(await lists.moveNext(), isTrue);
      expect(lists.current!.friends, [user('b', 'Bob')]);
    });

    test('are kept per account', () async {
      serve(friendships: [friendship('a', 'Amy')]);
      await friends.refresh();

      await signIn('user-2');

      expect(await friends.watchLists().first, isNull);
    });

    test('are not cached when the account changed mid-fetch', () async {
      serve(before: () => signIn('user-2'));

      await friends.refresh();

      expect(await database.select(database.friendsSyncs).get(), isEmpty);
    });

    test('a failed fetch keeps the cache', () async {
      serve(friendships: [friendship('a', 'Amy')]);
      await friends.refresh();
      respond = (_) async => throw ClientException('down');

      await expectLater(friends.refresh(), throwsA(isA<NetworkException>()));

      final lists = await friends.watchLists().first;
      expect(lists!.friends, [user('a', 'Amy')]);
    });

    test('cannot be fetched or read signed out', () async {
      serve();
      await client.auth.signOut();

      await expectLater(friends.refresh(), throwsA(isA<ServerException>()));
      expect(await friends.watchLists().first, isNull);
    });
  });

  test('has no remote changes to watch when signed out', () async {
    expect(await friends.watchRemoteChanges().isEmpty, isTrue);
  });

  group('friend actions', () {
    const me = 'user-1';
    const sam = FriendUser(id: 'sam', username: 'sam_o', displayName: 'Sam');

    /// What the action function answers. The lists fetch as [requests].
    var result = 'sent';
    var requests = <Object>[];

    Future<void> signIn([String userId = me]) => client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'access',
        'token_type': 'bearer',
        'refresh_token': 'refresh',
        'user': {
          'id': userId,
          'aud': 'authenticated',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );

    Response json(Object body, BaseRequest request) => Response(
      jsonEncode(body),
      200,
      request: request,
      headers: {'content-type': 'application/json'},
    );

    setUp(() async {
      result = 'sent';
      requests = [];
      respond = (request) async => json(
        request.url.path.contains('/rpc/')
            ? result
            : request.url.path.endsWith('/friend_requests')
            ? requests
            : <Object>[],
        request,
      );
      await signIn();
      // Lists are only read once they have been fetched.
      await friends.refresh();
      log.clear();
    });

    Future<FriendLists?> lists() => friends.watchLists().first;

    Map<String, Object> incoming() => {
      'sender_id': sam.id,
      'recipient_id': me,
      'created_at': '2026-01-01T10:00:00+00:00',
      'sender': {
        'id': sam.id,
        'username': sam.username,
        'display_name': sam.displayName,
      },
      'recipient': {'id': me, 'username': 'me', 'display_name': 'Me'},
    };

    Future<void> receiveRequest() async {
      requests = [incoming()];
      await friends.refresh();
      requests = [];
      log.clear();
    }

    for (final (action, function, parameter) in [
      (FriendAction.send, 'send_friend_request', 'p_recipient_id'),
      (FriendAction.cancel, 'cancel_friend_request', 'p_recipient_id'),
      (FriendAction.accept, 'accept_friend_request', 'p_sender_id'),
      (FriendAction.decline, 'decline_friend_request', 'p_sender_id'),
    ]) {
      test('${action.name} calls $function with the other user', () async {
        result = 'request_gone';

        await friends.perform(action, sam);

        final call = log.first;
        expect(call.url.path, endsWith('/rpc/$function'));
        expect(jsonDecode(call.body), {parameter: sam.id});
      });
    }

    for (final answer in ['sent', 'already_sent']) {
      test('"$answer" caches an outgoing request', () async {
        result = answer;

        final relation = await friends.perform(FriendAction.send, sam);

        expect(relation, FriendRelation.outgoing);
        expect((await lists())!.outgoing, [sam]);
      });
    }

    for (final answer in ['friends', 'already_friends', 'accepted']) {
      test('"$answer" caches a friend and drops the request', () async {
        await receiveRequest();
        result = answer;

        final relation = await friends.perform(FriendAction.accept, sam);

        expect(relation, FriendRelation.friends);
        expect(await lists(), const FriendLists(friends: [sam]));
      });
    }

    test('"declined" drops the request', () async {
      await receiveRequest();
      result = 'declined';

      final relation = await friends.perform(FriendAction.decline, sam);

      expect(relation, FriendRelation.none);
      expect(await lists(), const FriendLists());
    });

    test('"cancelled" drops the request', () async {
      await friends.perform(FriendAction.send, sam);
      result = 'cancelled';

      final relation = await friends.perform(FriendAction.cancel, sam);

      expect(relation, FriendRelation.none);
      expect(await lists(), const FriendLists());
    });

    test('a gone request is dropped', () async {
      await receiveRequest();
      result = 'request_gone';

      final relation = await friends.perform(FriendAction.accept, sam);

      expect(relation, isNull);
      expect(log.map((r) => r.url.pathSegments.last), [
        'accept_friend_request',
      ]);
      expect(await lists(), const FriendLists());
    });

    for (final answer in ['unfriended', 'not_friends']) {
      test('unfriend answering "$answer" drops the friend', () async {
        result = 'friends';
        await friends.perform(FriendAction.send, sam);
        log.clear();
        result = answer;

        await friends.unfriend(sam);

        expect(log.single.url.path, endsWith('/rpc/unfriend'));
        expect(jsonDecode(log.single.body), {'p_user_id': sam.id});
        expect(await lists(), const FriendLists());
      });
    }

    for (final (name, fail, error) in [
      (
        'offline',
        (BaseRequest request) async =>
            throw ClientException('down', request.url),
        isA<NetworkException>(),
      ),
      (
        'on an unexpected answer',
        (BaseRequest request) async => json('nope', request),
        isA<ServerException>(),
      ),
    ]) {
      test('unfriend keeps the friend $name', () async {
        result = 'friends';
        await friends.perform(FriendAction.send, sam);
        respond = fail;

        await expectLater(friends.unfriend(sam), throwsA(error));

        expect((await lists())!.friends, [sam]);
      });
    }

    test('a fetch overtaken by an action is made again', () async {
      final answer = respond;
      final release = Completer<void>();
      var held = false;
      respond = (request) async {
        if (!held && request.url.path.endsWith('/friendships')) {
          held = true;
          await release.future;
        }
        return await answer(request);
      };
      final refresh = friends.refresh();
      await pumpEventQueue();

      await friends.perform(FriendAction.send, sam);
      // The server now has the request.
      requests = [
        {
          'sender_id': me,
          'recipient_id': sam.id,
          'created_at': '2026-01-01T10:00:00+00:00',
          'sender': incoming()['recipient'],
          'recipient': incoming()['sender'],
        },
      ];
      release.complete();
      await refresh;

      expect((await lists())!.outgoing, [sam]);
    });

    for (final answer in ['self', 'not_found']) {
      test('"$answer" is a server error', () async {
        result = answer;

        await expectLater(
          friends.perform(FriendAction.send, sam),
          throwsA(isA<ServerException>()),
        );
      });
    }

    test('offline, fails and caches nothing', () async {
      respond = (request) async => throw ClientException('down', request.url);

      await expectLater(
        friends.perform(FriendAction.send, sam),
        throwsA(isA<NetworkException>()),
      );

      expect(connectivity.status, ConnectivityStatus.offline);
      expect(await lists(), const FriendLists());
    });

    test('caches nothing when the account changed mid-action', () async {
      respond = (request) async {
        await signIn('user-2');
        return json('sent', request);
      };

      await friends.perform(FriendAction.send, sam);

      expect(
        await database.select(database.cachedFriendRequests).get(),
        isEmpty,
      );
    });
  });

  group('the remote changes channel', () {
    String segment(Map<String, Object> json) =>
        base64Url.encode(utf8.encode(jsonEncode(json)));

    /// Listens to a signed-in repository's remote changes on [server].
    void watch(
      FakeRealtimeServer server,
      void Function(
        FakeAsync async,
        List<void> events,
        StreamSubscription<void> subscription,
        SupabaseClient client,
      )
      body,
    ) {
      fakeAsync((async) {
        final client = SupabaseClient(
          'http://localhost:54321',
          'key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          realtimeClientOptions: RealtimeClientOptions(
            transport: server.connect,
          ),
        );
        unawaited(
          client.auth.setInitialSession(
            jsonEncode({
              'access_token':
                  '${segment({'alg': 'HS256'})}.'
                  '${segment({'exp': 4000000000})}.c2ln',
              'token_type': 'bearer',
              'refresh_token': 'refresh',
              'user': {
                'id': 'user-1',
                'aud': 'authenticated',
                'app_metadata': <String, Object>{},
                'user_metadata': <String, Object>{},
                'created_at': '2026-01-01T00:00:00Z',
              },
            }),
          ),
        );
        async.flushMicrotasks();
        final events = <void>[];
        final subscription = FriendsRepository(
          client,
          connectivity,
          database,
        ).watchRemoteChanges().listen(events.add);
        async.flushMicrotasks();

        body(async, events, subscription, client);

        unawaited(subscription.cancel());
        unawaited(client.dispose());
        async.flushMicrotasks();
      });
    }

    test('reports the connection and each change', () {
      final server = FakeRealtimeServer();

      watch(server, (async, events, _, _) {
        expect(events, hasLength(1));

        server.broadcast('friends_changed');
        async.flushMicrotasks();

        expect(events, hasLength(2));
      });
    });

    test('is joined again after a refusal, without going offline', () {
      final server = FakeRealtimeServer(refusals: 2);

      watch(server, (async, events, _, _) {
        expect(server.joins, 1);
        expect(events, isEmpty);
        expect(connectivity.status, ConnectivityStatus.online);

        async.elapse(FriendsRepository.rejoinDelay);
        expect(server.joins, 2);

        async.elapse(FriendsRepository.rejoinDelay);
        expect(server.joins, 3);
        expect(events, hasLength(1));
        expect(connectivity.status, ConnectivityStatus.online);
      });
    });

    test('is joined again after the server closes it', () {
      final server = FakeRealtimeServer();

      watch(server, (async, events, _, _) {
        server.closeChannel();
        async.elapse(FriendsRepository.rejoinDelay);

        expect(server.joins, 2);
        expect(events, hasLength(2));
        expect(connectivity.status, ConnectivityStatus.online);

        server.broadcast('friends_changed');
        async.flushMicrotasks();

        expect(events, hasLength(3));
      });
    });

    for (final (name, refusals, lose) in [
      // Two refusals: `watch`'s own join takes the first.
      ('refused', 2, (FakeRealtimeServer server) {}),
      (
        'closed by the server',
        0,
        (FakeRealtimeServer server) => server.closeChannel(),
      ),
    ]) {
      test('$name, is not joined again until the app is shown', () {
        final server = FakeRealtimeServer(refusals: refusals);

        watch(server, (async, _, subscription, client) {
          // Only the sync listens, as in the app.
          unawaited(subscription.cancel());
          async.flushMicrotasks();
          final joinsBefore = server.joins;
          final repository = FriendsRepository(client, connectivity, database);
          final sync = SyncCubit(
            steps: const [],
            connectivity: connectivity,
            triggers: [repository.watchRemoteChanges],
          );
          async.flushMicrotasks();
          // The first join of this listener is the one that is lost.
          lose(server);
          async.flushMicrotasks();

          // Hidden; the SDK then disconnects the socket.
          sync.pause();
          unawaited(client.realtime.disconnect());
          async.elapse(const Duration(seconds: 30));

          expect(server.joins, joinsBefore + 1);
          expect(client.realtime.isConnected, isFalse);

          sync.resume();
          async.flushMicrotasks();

          expect(server.joins, joinsBefore + 2);
          expect(client.realtime.isConnected, isTrue);

          unawaited(sync.close());
          async.flushMicrotasks();
        });
      });
    }

    test('is joined again when the app is shown straight after hiding', () {
      final server = FakeRealtimeServer();

      watch(server, (async, _, subscription, client) {
        unawaited(subscription.cancel());
        async.flushMicrotasks();
        var runs = 0;
        final repository = FriendsRepository(client, connectivity, database);
        final sync = SyncCubit(
          steps: [() async => runs++],
          connectivity: connectivity,
          triggers: [repository.watchRemoteChanges],
        );
        async.flushMicrotasks();

        // Nothing is flushed between them, so the old channel is still leaving.
        sync
          ..pause()
          ..resume();
        async.flushMicrotasks();
        runs = 0;
        server.broadcast('friends_changed');
        async.flushMicrotasks();

        expect(runs, 1);

        unawaited(sync.close());
        async.flushMicrotasks();
      });
    });

    test('counts a lost connection as offline', () {
      final server = FakeRealtimeServer();

      watch(server, (async, events, _, _) {
        server.drop();
        async.flushMicrotasks();

        expect(connectivity.status, ConnectivityStatus.offline);
      });
    });

    for (final refusals in [0, 1]) {
      test('is not joined again once cancelled, $refusals refusals', () {
        final server = FakeRealtimeServer(refusals: refusals);

        watch(server, (async, events, subscription, _) {
          unawaited(subscription.cancel());
          async.elapse(const Duration(minutes: 1));

          expect(server.joins, 1);
        });
      });
    }
  });
}
