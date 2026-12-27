import 'dart:async';
import 'dart:convert';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late Request sent;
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
    client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) {
        sent = request;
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
}
