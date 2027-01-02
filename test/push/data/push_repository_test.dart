import 'dart:async';
import 'dart:convert';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:clock/clock.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/incoming_pushes.dart';

void main() {
  late List<String> calls;
  late List<String> logged;
  late List<(String, Object?)> requests;
  late bool offline;
  late bool refused;
  late String? fcmToken;

  setUp(() {
    calls = [];
    logged = [];
    requests = [];
    offline = false;
    refused = false;
    fcmToken = 'fcm-token';
  });

  PushRepository repository({
    Future<void> Function()? initialize,
    Future<String?> Function()? fetchToken,
    Stream<String> Function()? tokenRefreshes,
    bool supported = true,
    ConnectivityRepository? connectivity,
    Stream<RemoteMessage> Function()? foregroundMessages,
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
        if (refused) {
          return http.Response('{"message":"no"}', 403, request: request);
        }
        return http.Response('', 204, request: request);
      }),
    );
    addTearDown(client.dispose);
    var tracker = connectivity;
    if (tracker == null) {
      tracker = ConnectivityRepository(hasNetwork: const Stream.empty());
      addTearDown(tracker.dispose);
    }
    return PushRepository(
      client,
      tracker,
      initialize: initialize ?? () async => calls.add('initialize'),
      fetchToken:
          fetchToken ??
          () async {
            calls.add('fetchToken');
            return fcmToken;
          },
      tokenRefreshes: tokenRefreshes ?? () => const Stream.empty(),
      foregroundMessages: foregroundMessages ?? () => const Stream.empty(),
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

  test('logs a token once, until it changes', () async {
    final push = repository();

    await push.token();
    await push.token();
    fcmToken = 'new-token';
    await push.token();

    expect(logged, ['pushTokenObtained', 'pushTokenObtained']);
  });

  group('when FCM never answers', () {
    late PushRepository push;

    // Built outside the fake clock of the test, so that disposing ends.
    setUp(() {
      push = repository(fetchToken: () => Completer<String?>().future);
    });

    testWidgets('token gives up with null', (tester) async {
      String? result = 'pending';
      unawaited(push.token().then((token) => result = token));

      await tester.pump(PushRepository.tokenTimeout);

      expect(result, isNull);
      expect(logged, ['pushUnavailable: TimeoutException']);
    });
  });

  group('registration', () {
    /// Runs the step and waits for the work it started.
    Future<void> run(Future<void> Function() step) async {
      await step();
      await pumpEventQueue();
    }

    test('registers the token once while it stays the same', () async {
      final register = repository().registration();

      await run(register);
      await run(register);

      expect(requests, [sent('register_push_token', 'fcm-token')]);
    });

    test('registers again when the token has changed', () async {
      final register = repository().registration();

      await run(register);
      fcmToken = 'new-token';
      await run(register);

      expect(requests, [
        sent('register_push_token', 'fcm-token'),
        sent('register_push_token', 'new-token'),
      ]);
    });

    test('registers again for the next session', () async {
      final push = repository();

      await run(push.registration());
      await run(push.registration());

      expect(requests, hasLength(2));
    });

    test('sends nothing without a token', () async {
      fcmToken = null;

      await run(repository().registration());

      expect(requests, isEmpty);
    });

    test('tries again after a failure', () async {
      final register = repository().registration();
      offline = true;
      await run(register);
      expect(requests, isEmpty);

      offline = false;
      await run(register);

      expect(requests, [sent('register_push_token', 'fcm-token')]);
    });

    test('registers a token that changed while it was running', () async {
      final answers = [Completer<String?>(), Completer<String?>()];
      var asked = 0;
      final register = repository(fetchToken: () => answers[asked++].future)
          .registration();

      await run(register);
      await run(register);
      answers[0].complete('old-token');
      answers[1].complete('new-token');
      await pumpEventQueue();

      expect(requests, [
        sent('register_push_token', 'old-token'),
        sent('register_push_token', 'new-token'),
      ]);
    });

    test('does not register after unregister has started', () async {
      final answer = Completer<String?>();
      final push = repository(fetchToken: () => answer.future);
      final register = push.registration();

      await run(register);
      // A sync run while FCM is still working asks for another pass.
      await run(register);
      final removal = push.unregister();
      answer.complete('fcm-token');
      await removal;
      await pumpEventQueue();

      expect(requests, [sent('remove_push_token', 'fcm-token')]);
    });

    test('does not register after unregister has completed', () async {
      final push = repository();
      final register = push.registration();

      await push.unregister();
      await run(register);

      expect(requests, [sent('remove_push_token', 'fcm-token')]);
    });

    test('logs a refusal by the server', () async {
      refused = true;

      await run(repository().registration());

      expect(logged, [
        'pushTokenObtained',
        'pushRegistrationFailed: ServerException',
      ]);
    });

    test('does not hold up a sync while FCM hangs', () async {
      final connectivity = ConnectivityRepository(
        hasNetwork: const Stream.empty(),
      );
      final push = repository(
        fetchToken: () => Completer<String?>().future,
        connectivity: connectivity,
      );
      final messages = StreamController<void>();
      var refreshes = 0;
      final sync = SyncCubit(
        connectivity: connectivity,
        steps: [
          () => connectivity.track(() async => refreshes++),
          push.registration(),
        ],
        triggers: [() => messages.stream],
      );
      addTearDown(() async {
        await sync.close();
        await messages.close();
        await connectivity.dispose();
      });
      await pumpEventQueue();

      messages.add(null);
      await pumpEventQueue();
      expect(refreshes, 2);

      await expectLater(
        connectivity.track(() async => throw const NetworkException()),
        throwsA(isA<NetworkException>()),
      );
      await pumpEventQueue();
      expect(sync.state, SyncStatus.offline);
      sync.resume();
      await pumpEventQueue();
      expect(sync.state, SyncStatus.online);
      expect(refreshes, 3);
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

  group('watchForegroundPushes', () {
    final now = DateTime(2027, 1, 2, 12);

    Future<List<IncomingPush>> received(
      List<RemoteMessage> messages, {
      Future<void> Function()? initialize,
      bool supported = true,
    }) => withClock(
      Clock.fixed(now),
      () => repository(
        initialize: initialize,
        supported: supported,
        foregroundMessages: () => Stream.fromIterable(messages),
      ).watchForegroundPushes().toList(),
    );

    RemoteMessage message({String text = 'hi', Duration? age}) => RemoteMessage(
      data: pushData(text: text),
      sentTime: age == null ? null : now.subtract(age),
    );

    test('gives the pushes FCM delivers to the open app', () async {
      expect(await received([message()]), [messagePush()]);
    });

    test('drops one sent more than a minute ago', () async {
      final pushes = await received([
        message(text: 'old', age: const Duration(seconds: 61)),
        message(text: 'recent', age: const Duration(minutes: 1)),
        message(text: 'no time'),
      ]);

      expect(pushes.map((push) => push.text), ['recent', 'no time']);
    });

    test('drops what is no push', () async {
      expect(await received([const RemoteMessage()]), isEmpty);
    });

    test('is empty in a browser', () async {
      expect(await received([message()], supported: false), isEmpty);
      expect(calls, isEmpty);
    });

    test('is empty without a Firebase config', () async {
      final pushes = await received([
        message(),
      ], initialize: () async => throw PlatformException(code: 'no-config'));

      expect(pushes, isEmpty);
      expect(logged, ['pushUnavailable: PlatformException']);
    });
  });
}
