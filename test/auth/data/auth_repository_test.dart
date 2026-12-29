import 'dart:async';
import 'dart:convert';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/db/wipe.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, AuthFlowType, SupabaseClient;

import '../../helpers/table_rows.dart';

void main() {
  late ConnectivityRepository connectivity;
  late List<Request> requests;
  late AppDatabase database;
  late SupabaseClient client;

  setUp(() {
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    requests = [];
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await connectivity.dispose();
    await database.close();
  });

  AuthRepository repository(
    Future<Response> Function(Request) handler, {
    List<Future<void> Function()> beforeSignOut = const [],
  }) {
    client = SupabaseClient(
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
    return AuthRepository(
      client,
      connectivity,
      database,
      beforeSignOut: beforeSignOut,
    );
  }

  Future<Response> Function(Request) reply(int status, Object? body) =>
      (request) async => Response(
        jsonEncode(body),
        status,
        request: request,
        headers: {'content-type': 'application/json'},
      );

  const session = {
    'access_token': 'access',
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh',
    'user': {
      'id': 'user-1',
      'aud': 'authenticated',
      'email': 'maya@example.com',
      'app_metadata': <String, Object>{},
      'user_metadata': <String, Object>{},
      'created_at': '2026-12-26T00:00:00Z',
    },
  };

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

  test('verifies an emailed code', () async {
    final auth = repository(reply(200, session));

    expect(await auth.verifyCode('maya@example.com', '123456'), isTrue);
    expect(requests.single.url.path, '/auth/v1/verify');
    final body = jsonDecode(requests.single.body) as Map;
    expect(body['token'], '123456');
    expect(body['type'], 'email');
    expect(auth.signedInEmail, 'maya@example.com');
  });

  test('a wrong or expired code is rejected, not an error', () async {
    final auth = repository(
      reply(403, {'error_code': 'otp_expired', 'msg': 'Token has expired'}),
    );

    expect(await auth.verifyCode('maya@example.com', '123456'), isFalse);
    expect(connectivity.status, ConnectivityStatus.online);
  });

  test('any other refusal to verify is a server error', () async {
    final auth = repository(
      reply(403, {'error_code': 'user_banned', 'msg': 'Banned'}),
    );

    await expectLater(
      auth.verifyCode('maya@example.com', '123456'),
      throwsA(isA<ServerException>()),
    );
  });

  test('knows whether the signed-in account has a profile', () async {
    Future<bool> hasProfile(List<Object> rows) async {
      final auth = repository(
        (request) => reply(
          200,
          request.url.path == '/auth/v1/verify' ? session : rows,
        )(request),
      );
      await auth.verifyCode('maya@example.com', '123456');
      requests.clear();
      return await auth.hasProfile();
    }

    expect(await hasProfile([]), isFalse);
    // Friends' profiles are readable too, so it asks for its own.
    expect(requests.single.url.path, '/rest/v1/profiles');
    expect(requests.single.url.queryParameters['id'], 'eq.user-1');

    expect(
      await hasProfile([
        {'username': 'maya', 'display_name': 'Maya'},
      ]),
      isTrue,
    );
  });

  group('finishing signup', () {
    Future<AuthRepository> signedIn({
      Response Function(Request)? password,
      String result = 'created',
    }) async {
      final auth = repository((request) async {
        final path = request.url.path;
        if (path == '/auth/v1/user' && password != null) {
          return password(request);
        }
        return await reply(200, switch (path) {
          '/auth/v1/verify' => session,
          '/auth/v1/user' => session['user'],
          _ => result,
        })(request);
      });
      await auth.verifyCode('maya@example.com', '123456');
      requests.clear();
      return auth;
    }

    Future<bool> complete(AuthRepository auth) => auth.completeSignUp(
      password: 'correct horse',
      displayName: 'Maya',
      username: 'maya_p',
    );

    Response refusal(String code) => Response(
      jsonEncode({'error_code': code, 'msg': code}),
      422,
      headers: {'content-type': 'application/json'},
    );

    test('sets the password, then creates the profile', () async {
      final auth = await signedIn();

      expect(await complete(auth), isTrue);
      expect(requests.map((request) => request.url.path), [
        '/auth/v1/user',
        '/rest/v1/rpc/complete_profile',
      ]);
      expect(jsonDecode(requests.first.body), {'password': 'correct horse'});
      expect(jsonDecode(requests.last.body), {
        'p_username': 'maya_p',
        'p_display_name': 'Maya',
      });
    });

    test('carries on when an earlier attempt set the password', () async {
      final auth = await signedIn(password: (_) => refusal('same_password'));

      expect(await complete(auth), isTrue);
      expect(requests.last.url.path, '/rest/v1/rpc/complete_profile');
    });

    test('stops when the password is refused', () async {
      final auth = await signedIn(password: (_) => refusal('weak_password'));

      await expectLater(complete(auth), throwsA(isA<ServerException>()));
      expect(requests, hasLength(1));
    });

    test('counts an already set up profile as success', () async {
      final auth = await signedIn(result: 'already_set_up');

      expect(await complete(auth), isTrue);
    });

    test('reports a taken username', () async {
      final auth = await signedIn(result: 'username_taken');

      expect(await complete(auth), isFalse);
    });

    test('signs out locally even when the server is unreachable', () async {
      final auth = await signedIn(
        password: (request) => throw ClientException('down', request.url),
      );
      expect(auth.signedInEmail, isNotNull);

      auth.signOutLocally();

      expect(auth.signedInEmail, isNull);
    });
  });

  group('resetting a password', () {
    test('requests a reset code', () async {
      final auth = repository(reply(200, <String, Object>{}));

      await auth.requestResetCode('maya@example.com');

      expect(requests.single.url.path, '/auth/v1/recover');
      final body = jsonDecode(requests.single.body) as Map;
      expect(body['email'], 'maya@example.com');
    });

    test('a reset code requested too soon counts as requested', () async {
      final auth = repository(
        reply(429, {'error_code': 'over_email_send_rate_limit', 'msg': 'no'}),
      );

      await expectLater(auth.requestResetCode('maya@example.com'), completes);
    });

    test('an address the server rejects is an invalid email', () async {
      final auth = repository(
        reply(400, {'error_code': 'validation_failed', 'msg': 'no'}),
      );

      await expectLater(
        auth.requestResetCode('maya@'),
        throwsA(isA<InvalidEmailException>()),
      );
    });

    test('no connection is a network error', () async {
      final auth = repository(unreachable);

      await expectLater(
        auth.requestResetCode('maya@example.com'),
        throwsA(isA<NetworkException>()),
      );
    });

    test('verifies a reset code, signing in', () async {
      final auth = repository(reply(200, session));

      expect(await auth.verifyResetCode('maya@example.com', '482913'), isTrue);
      final body = jsonDecode(requests.single.body) as Map;
      expect(requests.single.url.path, '/auth/v1/verify');
      expect(body['type'], 'recovery');
      expect(body['token'], '482913');
    });

    test('a wrong or expired reset code is rejected', () async {
      final auth = repository(
        reply(403, {'error_code': 'otp_expired', 'msg': 'no'}),
      );

      expect(await auth.verifyResetCode('maya@example.com', '000000'), isFalse);
    });

    test('sets the new password', () async {
      final auth = repository(reply(204, null));

      await auth.setPassword('new-password');

      expect(requests.single.url.path, '/rest/v1/rpc/reset_password');
      expect(jsonDecode(requests.single.body), {'p_password': 'new-password'});
    });

    test('a refused password change is a server error', () async {
      final auth = repository(reply(403, {'code': '42501', 'message': 'no'}));

      await expectLater(
        auth.setPassword('new-password'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('session', () {
    /// A stored session, restored the way the app does it at startup.
    Future<void> restore([String userId = 'user-1', String? accessToken]) =>
        client.auth.setInitialSession(
          jsonEncode({
            ...session,
            'access_token': ?accessToken,
            'user': {...session['user']! as Map, 'id': userId},
          }),
        );

    Future<Response> Function(Request) profile({required bool exists}) => reply(
      200,
      exists
          ? [
              {'username': 'maya_p', 'display_name': 'Maya Patel'},
            ]
          : <Object>[],
    );

    test('logs in with email and password', () async {
      final auth = repository(reply(200, session));

      expect(await auth.logIn('maya@example.com', 'correct horse'), isTrue);
      expect(requests.single.url.path, '/auth/v1/token');
      expect(requests.single.url.queryParameters['grant_type'], 'password');
      expect(auth.signedInEmail, 'maya@example.com');
    });

    for (final code in [
      'invalid_credentials',
      'email_not_confirmed',
      'validation_failed',
    ]) {
      test('a log in refused with $code is wrong credentials', () async {
        final auth = repository(reply(400, {'error_code': code, 'msg': 'no'}));

        expect(await auth.logIn('maya@example.com', 'wrong'), isFalse);
      });
    }

    test('any other refused log in is a server error', () async {
      final auth = repository(reply(500, {'error_code': 'x', 'msg': 'no'}));

      await expectLater(
        auth.logIn('maya@example.com', 'pw'),
        throwsA(isA<ServerException>()),
      );
    });

    test('a finished account is known without a connection', () async {
      var offline = false;
      final auth = repository(
        (request) =>
            offline ? unreachable(request) : profile(exists: true)(request),
      );
      await restore();
      expect(await auth.hasProfile(), isTrue);

      offline = true;
      requests.clear();

      expect(await auth.hasProfile(), isTrue);
      expect(requests, isEmpty);
    });

    test('an account without a profile is asked about again', () async {
      final auth = repository(profile(exists: false));
      await restore();

      expect(await auth.hasProfile(), isFalse);
      expect(await auth.hasProfile(), isFalse);
      expect(requests, hasLength(2));
    });

    test('completing signup is remembered for that account only', () async {
      final auth = repository(
        (request) => switch (request.url.path) {
          '/auth/v1/user' => reply(200, session['user'])(request),
          '/rest/v1/rpc/complete_profile' => reply(200, 'created')(request),
          _ => profile(exists: false)(request),
        },
      );
      await restore();
      await auth.completeSignUp(
        password: 'correct horse',
        displayName: 'Maya',
        username: 'maya_p',
      );

      expect(await auth.hasProfile(), isTrue);
      await restore('user-2');
      expect(await auth.hasProfile(), isFalse);
    });

    const maya = Profile(username: 'maya_p', displayName: 'Maya Patel');

    /// A server holding one profile, which an update changes.
    Future<Response> Function(Request) server({
      String username = 'maya_p',
      String displayName = 'Maya Patel',
    }) {
      var name = displayName;
      return (request) {
        if (request.method == 'PATCH') {
          name = (jsonDecode(request.body) as Map)['display_name'] as String;
        }
        return reply(200, {'username': username, 'display_name': name})(
          request,
        );
      };
    }

    test('a refreshed profile is cached', () async {
      final auth = repository(server());
      await restore();
      expect(await auth.watchProfile().first, isNull);

      await auth.refreshProfile();

      expect(await auth.watchProfile().first, maya);
      expect(requests.single.url.path, '/rest/v1/profiles');
      expect(requests.single.url.queryParameters['id'], 'eq.user-1');
    });

    test("one account never sees another's cached profile", () async {
      final auth = repository(server());
      await restore();
      await auth.refreshProfile();

      await restore('user-2');

      expect(await auth.watchProfile().first, isNull);
    });

    test('there is no profile to watch when signed out', () async {
      final auth = repository(server());

      expect(await auth.watchProfile().first, isNull);
    });

    test('a saved display name reaches the server and the cache', () async {
      final auth = repository(server());
      await restore();
      await auth.refreshProfile();
      requests.clear();
      final names = auth.watchProfile().map((p) => p?.displayName);
      final seen = expectLater(names, emitsInOrder(['Maya Patel', 'Maya P.']));

      await auth.updateDisplayName('Maya P.');

      await seen;
      expect(requests.single.method, 'PATCH');
      expect(requests.single.url.queryParameters['id'], 'eq.user-1');
      expect(jsonDecode(requests.single.body), {'display_name': 'Maya P.'});
    });

    test('a failed save leaves the cache alone', () async {
      var offline = false;
      final auth = repository(
        (request) => offline ? unreachable(request) : server()(request),
      );
      await restore();
      await auth.refreshProfile();
      offline = true;

      await expectLater(
        auth.updateDisplayName('Maya P.'),
        throwsA(isA<NetworkException>()),
      );

      expect(await auth.watchProfile().first, maya);
      expect(connectivity.status, ConnectivityStatus.offline);
    });

    test('a refresh that started before a save does not undo it', () async {
      final slow = Completer<void>();
      var held = false;
      final handler = server();
      final auth = repository((request) async {
        if (request.method == 'GET' && !held) {
          held = true;
          final stale = await handler(request);
          await slow.future;
          return stale;
        }
        return await handler(request);
      });
      await restore();

      final refresh = auth.refreshProfile();
      await pumpEventQueue();
      await auth.updateDisplayName('Maya P.');
      slow.complete();
      await refresh;

      expect((await auth.watchProfile().first)!.displayName, 'Maya P.');
    });

    test('a refused save is a server error', () async {
      final auth = repository(reply(400, {'code': '23514', 'message': 'no'}));
      await restore();

      await expectLater(
        auth.updateDisplayName(''),
        throwsA(isA<ServerException>()),
      );
    });

    test('checking for a profile caches it', () async {
      final auth = repository(profile(exists: true));
      await restore();

      await auth.hasProfile();

      expect(await auth.watchProfile().first, maya);
    });

    test('completing signup caches the new profile', () async {
      final auth = repository(
        (request) => switch (request.url.path) {
          '/auth/v1/user' => reply(200, session['user'])(request),
          _ => reply(200, 'created')(request),
        },
      );
      await restore();

      await auth.completeSignUp(
        password: 'correct horse',
        displayName: 'Maya Patel',
        username: 'maya_p',
      );

      expect(await auth.watchProfile().first, maya);
    });

    test('an account set up earlier keeps its own profile', () async {
      final auth = repository(
        (request) => switch (request.url.path) {
          '/auth/v1/user' => reply(200, session['user'])(request),
          _ => reply(200, 'already_set_up')(request),
        },
      );
      await restore();

      await auth.completeSignUp(
        password: 'correct horse',
        displayName: 'Other',
        username: 'other',
      );

      expect(await auth.watchProfile().first, isNull);
    });

    test('a wipe forgets that signup was completed', () async {
      var exists = true;
      final auth = repository((request) => profile(exists: exists)(request));
      await restore();
      await auth.hasProfile();

      await database.wipe();
      exists = false;

      expect(await auth.hasProfile(), isFalse);
    });

    test('a late profile check after a wipe records nothing', () async {
      final slow = Completer<void>();
      final handler = profile(exists: true);
      final auth = repository((request) async {
        await slow.future;
        return await handler(request);
      });
      await restore();

      final check = auth.hasProfile();
      await pumpEventQueue();
      auth.signOutLocally();
      await database.wipe();
      slow.complete();
      await check;

      expect((await rowCounts(database)).values, everyElement(0));
    });

    group('logging out', () {
      Future<Response> Function(Request) logout(int status) =>
          (request) => request.url.path == '/auth/v1/logout'
          ? reply(status, {'msg': 'no'})(request)
          : profile(exists: true)(request);

      Future<void> expectStillLoggedIn(AuthRepository auth) async {
        expect(auth.signedInEmail, isNotNull);
        expect((await rowCounts(database)).values, everyElement(1));
      }

      Future<void> expectLoggedOut(AuthRepository auth) async {
        expect(auth.signedInEmail, isNull);
        expect((await rowCounts(database)).values, everyElement(0));
      }

      setUp(() => seedEveryTable(database));

      test('ends the session on the server and wipes the data', () async {
        final auth = repository(reply(204, null));
        await restore();

        await auth.logOut();

        final request = requests.first;
        expect(request.url.path, '/auth/v1/logout');
        expect(request.url.queryParameters['scope'], 'local');
        expect(request.headers['Authorization'], 'Bearer access');
        await expectLoggedOut(auth);
      });

      test('offline keeps the session and the data', () async {
        final auth = repository(unreachable);
        await restore();

        await expectLater(auth.logOut(), throwsA(isA<NetworkException>()));

        await expectStillLoggedIn(auth);
      });

      test('a server failure keeps the session and the data', () async {
        final auth = repository(logout(500));
        await restore();

        await expectLater(auth.logOut(), throwsA(isA<ServerException>()));

        await expectStillLoggedIn(auth);
      });

      for (final status in [401, 403, 404]) {
        test('a session the server answers $status for is ended', () async {
          final auth = repository(logout(status));
          await restore();

          await auth.logOut();

          await expectLoggedOut(auth);
        });
      }

      group('with an expired access token', () {
        String segment(Map<String, Object> json) =>
            base64Url.encode(utf8.encode(jsonEncode(json)));
        final expired =
            '${segment({'alg': 'HS256'})}.${segment({'exp': 0})}.c2ln';

        Future<Response> Function(Request) refresh(
          Future<Response> Function(Request) handler,
        ) =>
            (request) => request.url.path == '/auth/v1/token'
            ? handler(request)
            : reply(204, null)(request);

        test('refreshes it before ending the session', () async {
          final auth = repository(
            refresh(reply(200, {...session, 'access_token': 'fresh'})),
          );
          await restore('user-1', expired);

          await auth.logOut();

          expect(requests[0].url.path, '/auth/v1/token');
          expect(requests[1].url.path, '/auth/v1/logout');
          expect(requests[1].headers['Authorization'], 'Bearer fresh');
          await expectLoggedOut(auth);
        });

        test('a rejected refresh means the session has ended', () async {
          final auth = repository(
            refresh(
              reply(400, {
                'error_code': 'refresh_token_not_found',
                'msg': 'no',
              }),
            ),
          );
          await restore('user-1', expired);

          await auth.logOut();

          await expectLoggedOut(auth);
        });

        test('a refresh that cannot reach the server stops it', () async {
          final auth = repository(refresh(unreachable));
          await restore('user-1', expired);

          fakeAsync((async) {
            Object? error;
            unawaited(
              auth.logOut().then<void>(
                (_) {},
                onError: (Object e) => error = e,
              ),
            );

            async.elapse(AuthRepository.requestTimeout);
            expect(error, isA<NetworkException>());
          });

          expect(
            requests.map((r) => r.url.path),
            isNot(contains('/auth/v1/logout')),
          );
          await expectStillLoggedIn(auth);
        });
      });

      test('runs the earlier steps while still signed in', () async {
        final seen = <(String?, int)>[];
        late final AuthRepository auth;
        auth = repository(
          reply(204, null),
          beforeSignOut: [
            () async => seen.add((auth.signedInEmail, requests.length)),
          ],
        );
        await restore();

        await auth.logOut();

        expect(seen, [('maya@example.com', 0)]);
      });

      test('a failing earlier step stops it', () async {
        final auth = repository(
          reply(204, null),
          beforeSignOut: [() async => throw const NetworkException()],
        );
        await restore();

        await expectLater(auth.logOut(), throwsA(isA<NetworkException>()));

        expect(requests, isEmpty);
        await expectStillLoggedIn(auth);
      });

      test('a step that times out ends it before the revoke', () async {
        var laterStep = false;
        final auth = repository(
          reply(204, null),
          beforeSignOut: [
            () => Future<void>.delayed(AuthRepository.requestTimeout * 2),
            () async => laterStep = true,
          ],
        );
        await restore();

        fakeAsync((async) {
          Object? error;
          unawaited(
            auth.logOut().then<void>((_) {}, onError: (Object e) => error = e),
          );

          async.elapse(AuthRepository.requestTimeout);
          expect(error, isA<NetworkException>());
          async.elapse(AuthRepository.requestTimeout * 2);
        });

        expect(laterStep, isFalse);
        expect(requests, isEmpty);
        await expectStillLoggedIn(auth);
      });

      test('goes ahead when FCM does not answer the push step', () async {
        final push = PushRepository(
          SupabaseClient(
            'http://localhost:54321',
            'key',
            authOptions: const AuthClientOptions(
              autoRefreshToken: false,
              authFlowType: AuthFlowType.implicit,
            ),
          ),
          connectivity,
          initialize: () async {},
          fetchToken: () => Completer<String?>().future,
          tokenRefreshes: () => const Stream.empty(),
          logger: AppLogger(sink: (_, _) {}),
        );
        final auth = repository(
          reply(204, null),
          beforeSignOut: [push.unregister],
        );
        await restore();

        fakeAsync((async) {
          unawaited(auth.logOut());
          async
            ..elapse(PushRepository.tokenTimeout)
            ..flushMicrotasks();
          expect(auth.signedInEmail, isNull);
        });
        await pumpEventQueue();

        expect(connectivity.status, ConnectivityStatus.online);
        await expectLoggedOut(auth);
      });

      test('anyway wipes and signs out with no network', () async {
        var stepped = false;
        final auth = repository(
          unreachable,
          beforeSignOut: [() async => stepped = true],
        );
        await restore();

        await auth.logOutAnyway();

        expect(stepped, isFalse);
        await expectLoggedOut(auth);
      });

      test('a failed wipe leaves it signed out, to be retried', () async {
        final auth = repository(reply(204, null));
        await restore();
        await database.customStatement(
          'CREATE TRIGGER no_delete BEFORE DELETE ON cached_profiles '
          "BEGIN SELECT RAISE(ABORT, 'no'); END",
        );

        await expectLater(auth.logOut(), throwsA(anything));

        expect(auth.signedInEmail, isNull);
        expect((await rowCounts(database)).values, everyElement(1));
        await database.customStatement('DROP TRIGGER no_delete');
        await auth.logOutAnyway();
        await expectLoggedOut(auth);
      });

      test('a profile arriving during the wipe is not cached', () async {
        final slow = Completer<void>();
        final auth = repository((request) async {
          if (request.method == 'GET') await slow.future;
          return await reply(200, {
            'username': 'maya_p',
            'display_name': 'Maya Patel',
          })(request);
        });
        await restore();

        final refresh = auth.refreshProfile();
        await pumpEventQueue();
        final loggingOut = auth.logOutAnyway();
        slow.complete();
        await Future.wait([refresh, loggingOut]);

        await expectLoggedOut(auth);
      });
    });

    test('reports a rejected refresh and keeps the local data', () async {
      final auth = repository(
        (request) => request.url.path == '/auth/v1/token'
            ? reply(400, {
                'error_code': 'refresh_token_not_found',
                'msg': 'no',
              })(request)
            : profile(exists: true)(request),
      );
      await restore();
      await auth.hasProfile();
      final before = await rowCounts(database);
      var expired = 0;
      final subscription = auth.sessionExpired.listen((_) => expired++);
      addTearDown(subscription.cancel);

      await expectLater(client.auth.refreshSession(), throwsA(anything));
      await pumpEventQueue();

      expect(expired, 1);
      expect(auth.signedInEmail, isNull);
      expect(await rowCounts(database), before);
      expect(before.values, contains(1));
    });

    test('signing out is not an expired session', () async {
      final auth = repository(reply(204, null));
      await restore();
      var expired = 0;
      final subscription = auth.sessionExpired.listen((_) => expired++);
      addTearDown(subscription.cancel);

      auth.signOutLocally();
      await pumpEventQueue();

      expect(expired, 0);
    });
  });
}
