import 'dart:async';
import 'dart:convert';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, AuthFlowType, SupabaseClient;

void main() {
  late ConnectivityRepository connectivity;
  late List<Request> requests;

  setUp(() {
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    requests = [];
  });

  tearDown(() => connectivity.dispose());

  AuthRepository repository(Future<Response> Function(Request) handler) {
    final client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
      httpClient: MockClient((request) {
        requests.add(request);
        return handler(request);
      }),
    );
    addTearDown(client.dispose);
    return AuthRepository(client, connectivity);
  }

  Future<Response> Function(Request) reply(int status, Object? body) =>
      (request) async => Response(
        jsonEncode(body),
        status,
        request: request,
        headers: {'content-type': 'application/json'},
      );

  Future<Response> unreachable(Request request) =>
      throw ClientException('Connection refused', request.url);

  test('asks the server whether an email is registered', () async {
    final auth = repository(reply(200, true));

    expect(await auth.isEmailRegistered('maya@example.com'), isTrue);
    expect(requests.single.url.path, '/rest/v1/rpc/is_email_registered');
    expect(jsonDecode(requests.single.body), {'p_email': 'maya@example.com'});
  });

  test('requests a code, creating the user', () async {
    final auth = repository(reply(200, <String, Object>{}));

    await auth.requestCode('maya@example.com');

    expect(requests.single.url.path, '/auth/v1/otp');
    final body = jsonDecode(requests.single.body) as Map;
    expect(body['email'], 'maya@example.com');
    expect(body['create_user'], isTrue);
  });

  test('a code requested too soon counts as requested', () async {
    final auth = repository(
      reply(429, {
        'error_code': 'over_email_send_rate_limit',
        'msg': 'For security purposes, you can only request this after 60 s.',
      }),
    );

    await expectLater(auth.requestCode('maya@example.com'), completes);
  });

  test('another rate limit is a server error', () async {
    final auth = repository(
      reply(429, {'error_code': 'over_request_rate_limit', 'msg': 'Slow down'}),
    );

    await expectLater(
      auth.requestCode('maya@example.com'),
      throwsA(isA<ServerException>()),
    );
  });

  for (final code in ['validation_failed', 'email_address_invalid']) {
    test('a code request refused with $code is an invalid email', () async {
      final auth = repository(
        reply(400, {'error_code': code, 'msg': 'Unable to validate email'}),
      );

      await expectLater(
        auth.requestCode('maya@example.com'),
        throwsA(isA<InvalidEmailException>()),
      );
      expect(connectivity.status, ConnectivityStatus.online);
    });
  }

  for (final (name, call) in [
    ('email check', (AuthRepository auth) => auth.isEmailRegistered('a@b.co')),
    ('code request', (AuthRepository auth) => auth.requestCode('a@b.co')),
  ]) {
    test('$name: no connection is a network error', () async {
      final auth = repository(unreachable);

      await expectLater(call(auth), throwsA(isA<NetworkException>()));
      expect(connectivity.status, ConnectivityStatus.offline);
    });

    test('$name: a server failure is a server error', () async {
      final auth = repository(reply(500, {'message': 'boom'}));

      await expectLater(call(auth), throwsA(isA<ServerException>()));
      expect(connectivity.status, ConnectivityStatus.online);
    });
  }

  test('a request with no answer times out as a network error', () {
    final auth = repository((_) => Completer<Response>().future);
    fakeAsync((async) {
      Object? error;
      unawaited(
        auth
            .isEmailRegistered('a@b.co')
            .then<void>((_) {}, onError: (Object e) => error = e),
      );

      async.elapse(AuthRepository.requestTimeout);

      expect(error, isA<NetworkException>());
    });
  });
}
