import 'dart:async';
import 'dart:convert';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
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
    friends = FriendsRepository(client, connectivity);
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
}
