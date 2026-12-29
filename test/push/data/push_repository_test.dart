import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> calls;
  late List<String> logged;

  setUp(() {
    calls = [];
    logged = [];
  });

  PushRepository repository({
    Future<void> Function()? initialize,
    Future<String?> Function()? fetchToken,
  }) => PushRepository(
    initialize: initialize ?? () async => calls.add('initialize'),
    fetchToken:
        fetchToken ??
        () async {
          calls.add('fetchToken');
          return 'fcm-token';
        },
    logger: AppLogger(sink: (message, _) => logged.add(message)),
  );

  test('returns the FCM token after initializing Firebase', () async {
    expect(await repository().token(), 'fcm-token');
    expect(calls, ['initialize', 'fetchToken']);
  });

  test('logs that a token was obtained, without the token', () async {
    await repository().token();

    expect(logged, ['pushTokenObtained']);
  });

  test('has no token in a build without a Firebase config', () async {
    final push = repository(
      initialize: () async => throw PlatformException(code: 'no-config'),
    );

    expect(await push.token(), isNull);
    expect(calls, isEmpty);
    expect(logged, ['pushUnavailable: PlatformException']);
  });

  test('has no token when FCM cannot provide one', () async {
    final push = repository(
      fetchToken: () async => throw PlatformException(code: 'offline'),
    );

    expect(await push.token(), isNull);
    expect(logged, ['pushUnavailable: PlatformException']);
  });

  test('has no token when FCM returns none', () async {
    final push = repository(fetchToken: () async => null);

    expect(await push.token(), isNull);
    expect(logged, ['pushUnavailable']);
  });
}
