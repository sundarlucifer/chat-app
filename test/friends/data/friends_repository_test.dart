import 'dart:convert';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late Request sent;
  late Future<Response> Function(Request) respond;
  late FriendsRepository friends;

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
    final client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) {
        sent = request;
        return respond(request);
      }),
    );
    addTearDown(client.dispose);
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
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
}
