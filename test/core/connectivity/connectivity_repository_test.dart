import 'dart:async';
import 'dart:io';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<bool> hasNetwork;
  late ConnectivityRepository repository;
  late List<ConnectivityStatus> changes;

  setUp(() {
    hasNetwork = StreamController<bool>(sync: true);
    repository = ConnectivityRepository(hasNetwork: hasNetwork.stream);
    changes = [];
    repository.changes.listen(changes.add);
  });

  tearDown(() async {
    await repository.dispose();
    await hasNetwork.close();
  });

  test('starts online', () {
    expect(repository.status, ConnectivityStatus.online);
  });

  test('is offline when the OS reports no network', () async {
    hasNetwork.add(false);
    await pumpEventQueue();

    expect(repository.status, ConnectivityStatus.offline);
    expect(changes, [ConnectivityStatus.offline]);
  });

  test('a network error sets offline while the OS reports a network', () {
    hasNetwork.add(true);

    repository.reportFailure(const SocketException('unreachable'));

    expect(repository.status, ConnectivityStatus.offline);
  });

  test('a successful request clears offline', () async {
    repository
      ..reportFailure(const NetworkException())
      ..reportSuccess();
    await pumpEventQueue();

    expect(repository.status, ConnectivityStatus.online);
    expect(changes, [ConnectivityStatus.offline, ConnectivityStatus.online]);
  });

  test('an OS connected event alone does not clear offline', () {
    hasNetwork
      ..add(false)
      ..add(true);

    expect(repository.status, ConnectivityStatus.offline);
  });

  test('an error that is not from the network changes nothing', () {
    repository.reportFailure(StateError('server said no'));
    expect(repository.status, ConnectivityStatus.online);

    repository
      ..reportFailure(const NetworkException())
      ..reportFailure(StateError('server said no'));
    expect(repository.status, ConnectivityStatus.offline);
  });

  test('emits only when the status changes', () async {
    repository
      ..reportSuccess()
      ..reportFailure(const NetworkException())
      ..reportFailure(const NetworkException());
    await pumpEventQueue();

    expect(changes, [ConnectivityStatus.offline]);
  });

  group('track', () {
    test('returns the result and clears offline', () async {
      repository.reportFailure(const NetworkException());

      expect(await repository.track(() async => 7), 7);
      expect(repository.status, ConnectivityStatus.online);
    });

    test('rethrows a network error and sets offline', () async {
      await expectLater(
        repository.track<void>(() async => throw const NetworkException()),
        throwsA(isA<NetworkException>()),
      );

      expect(repository.status, ConnectivityStatus.offline);
    });

    test('a failure older than the latest success is ignored', () async {
      final older = Completer<void>();
      final failed = expectLater(
        repository.track(() => older.future),
        throwsA(isA<NetworkException>()),
      );
      await repository.track(() async {});

      older.completeError(const NetworkException());
      await failed;

      expect(repository.status, ConnectivityStatus.online);
    });

    test('a failure with no newer success sets offline', () async {
      await repository.track(() async {});
      final first = Completer<void>();
      final second = Completer<void>();
      final failed = Future.wait([
        for (final request in [first, second])
          expectLater(
            repository.track(() => request.future),
            throwsA(isA<NetworkException>()),
          ),
      ]);

      second.completeError(const NetworkException());
      first.completeError(const NetworkException());
      await failed;

      expect(repository.status, ConnectivityStatus.offline);
    });
  });

  test('reports a network coming back only while offline', () async {
    var restored = 0;
    repository.networkRestored.listen((_) => restored++);

    hasNetwork.add(true);
    await pumpEventQueue();
    expect(restored, 0);

    hasNetwork
      ..add(false)
      ..add(true);
    await pumpEventQueue();
    expect(restored, 1);
    expect(repository.status, ConnectivityStatus.offline);
  });

  test('stops listening to the OS when disposed', () async {
    await repository.dispose();

    expect(hasNetwork.hasListener, isFalse);
  });
}
