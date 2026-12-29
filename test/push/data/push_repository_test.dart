import 'dart:async';
import 'dart:convert';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late List<String> calls;
  late List<String> logged;
  late List<(String, Object?)> requests;
  late bool offline;
  late String? fcmToken;

  setUp(() {
    calls = [];
    logged = [];
    requests = [];
    offline = false;
    fcmToken = 'fcm-token';
  });

  PushRepository repository({
    Future<void> Function()? initialize,
    Future<String?> Function()? fetchToken,
    Stream<String> Function()? tokenRefreshes,
    bool supported = true,
  }) {
    final client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
      httpClient: MockClient((request) async {
        if (offline) throw http.ClientException('offline');
        requests.add((request.url.pathSegments.last, jsonDecode(request.body)));
        return http.Response('', 204, request: request);
      }),
    );
    addTearDown(client.dispose);
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    addTearDown(connectivity.dispose);
    return PushRepository(
      client,
      connectivity,
      initialize: initialize ?? () async => calls.add('initialize'),
      fetchToken:
          fetchToken ??
          () async {
            calls.add('fetchToken');
            return fcmToken;
          },
      tokenRefreshes: tokenRefreshes ?? () => const Stream.empty(),
      supported: supported,
      logger: AppLogger(sink: (message, _) => logged.add(message)),
    );
  }

  Matcher sent(String function, String token) => isA<(String, Object?)>()
      .having((r) => r.$1, 'function', function)
      .having((r) => r.$2, 'params', {'p_token': token});

  group('token', () {
    test('returns the FCM token after initializing Firebase', () async {
      expect(await repository().token(), 'fcm-token');
      expect(calls, ['initialize', 'fetchToken']);
    });

    test('logs that a token was obtained, without the token', () async {
      await repository().token();

      expect(logged, ['pushTokenObtained']);
    });

    test('is null in a browser, which has no push', () async {
      expect(await repository(supported: false).token(), isNull);
      expect(calls, isEmpty);
    });

    test('is null in a build without a Firebase config', () async {
      final push = repository(
        initialize: () async => throw PlatformException(code: 'no-config'),
      );

      expect(await push.token(), isNull);
      expect(calls, isEmpty);
      expect(logged, ['pushUnavailable: PlatformException']);
    });

    test('is null when FCM cannot provide one', () async {
      final push = repository(
        fetchToken: () async => throw PlatformException(code: 'offline'),
      );

      expect(await push.token(), isNull);
      expect(logged, ['pushUnavailable: PlatformException']);
    });

    test('is null when FCM returns none', () async {
      fcmToken = null;

      expect(await repository().token(), isNull);
      expect(logged, ['pushUnavailable']);
    });
  });

  group('token, when FCM never answers', () {
    late PushRepository push;

    // Built outside the fake clock of the test, so that disposing ends.
    setUp(() {
      push = repository(fetchToken: () => Completer<String?>().future);
    });

    testWidgets('gives up with null', (tester) async {
      String? result = 'pending';
      unawaited(push.token().then((token) => result = token));

      await tester.pump(PushRepository.requestTimeout);

      expect(result, isNull);
      expect(logged, ['pushUnavailable: TimeoutException']);
    });
  });

  group('registration', () {
    test('registers the token once while it stays the same', () async {
      final register = repository().registration();

      await register();
      await register();

      expect(requests, [sent('register_push_token', 'fcm-token')]);
    });

    test('registers again when the token has changed', () async {
      final register = repository().registration();

      await register();
      fcmToken = 'new-token';
      await register();

      expect(requests, [
        sent('register_push_token', 'fcm-token'),
        sent('register_push_token', 'new-token'),
      ]);
    });

    test('registers again for the next session', () async {
      final push = repository();

      await push.registration()();
      await push.registration()();

      expect(requests, hasLength(2));
    });

    test('sends nothing without a token', () async {
      fcmToken = null;

      await repository().registration()();

      expect(requests, isEmpty);
    });

    test('tries again after a failure', () async {
      final register = repository().registration();
      offline = true;
      await expectLater(register(), throwsA(isA<NetworkException>()));

      offline = false;
      await register();

      expect(requests, [sent('register_push_token', 'fcm-token')]);
    });
  });

  group('watchTokenRefresh', () {
    test('fires for each new token', () async {
      final push = repository(
        tokenRefreshes: () => Stream.fromIterable(['a', 'b']),
      );

      expect(await push.watchTokenRefresh().length, 2);
    });

    test('is empty in a browser', () async {
      final push = repository(
        supported: false,
        tokenRefreshes: () => Stream.value('a'),
      );

      expect(await push.watchTokenRefresh().length, 0);
      expect(calls, isEmpty);
    });

    test('is empty in a build without a Firebase config', () async {
      final push = repository(
        initialize: () async => throw PlatformException(code: 'no-config'),
        tokenRefreshes: () => Stream.value('a'),
      );

      expect(await push.watchTokenRefresh().length, 0);
      expect(logged, ['pushUnavailable: PlatformException']);
    });

    test('logs an error from FCM instead of passing it on', () async {
      final push = repository(
        tokenRefreshes: () => Stream.error(PlatformException(code: 'broken')),
      );

      expect(await push.watchTokenRefresh().length, 0);
      expect(logged, ['pushUnavailable: PlatformException']);
    });
  });

  group('unregister', () {
    test("removes this device's token", () async {
      await repository().unregister();

      expect(requests, [sent('remove_push_token', 'fcm-token')]);
    });

    test('sends nothing without a token', () async {
      fcmToken = null;

      await repository().unregister();

      expect(requests, isEmpty);
    });

    test('fails offline, so that log out can say so', () async {
      offline = true;

      await expectLater(
        repository().unregister(),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
