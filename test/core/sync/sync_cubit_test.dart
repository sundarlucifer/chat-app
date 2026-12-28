import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamController<bool> network;
  late StreamController<void> trigger;
  late ConnectivityRepository connectivity;
  late List<String> ran;
  Object? failure;
  Completer<void>? gate;

  Future<void> first() async {
    ran.add('first');
    await gate?.future;
    await connectivity.track(() async {
      final error = failure;
      // The test picks the kind of error.
      // ignore: only_throw_errors
      if (error != null) throw error;
    });
  }

  Future<void> second() async => ran.add('second');

  void reset() {
    network = StreamController<bool>(sync: true);
    trigger = StreamController<void>.broadcast(sync: true);
    connectivity = ConnectivityRepository(hasNetwork: network.stream);
    ran = [];
    failure = null;
    gate = null;
  }

  setUp(reset);

  SyncCubit build() => SyncCubit(
    steps: [first, second],
    connectivity: connectivity,
    triggers: [() => trigger.stream],
  );

  void run(void Function(FakeAsync async, SyncCubit cubit) body) =>
      fakeAsync((async) {
        reset();
        final cubit = build();
        async.flushMicrotasks();
        body(async, cubit);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });

  test('runs the steps in order when the app opens', () {
    run((async, cubit) {
      expect(ran, ['first', 'second']);
      expect(cubit.state, SyncStatus.online);
    });
  });

  test('runs once more for any number of triggers during a run', () {
    run((async, cubit) {
      ran.clear();
      gate = Completer();
      trigger
        ..add(null)
        ..add(null)
        ..add(null);
      async.flushMicrotasks();
      expect(ran, ['first']);

      gate!.complete();
      async.flushMicrotasks();

      expect(ran, ['first', 'second', 'first', 'second']);
    });
  });

  test('stops at a step that fails', () {
    run((async, cubit) {
      ran.clear();
      failure = const NetworkException();
      trigger.add(null);
      async.flushMicrotasks();

      expect(ran, ['first']);
      expect(cubit.state, SyncStatus.offline);
    });
  });

  test('retries while offline without announcing it', () {
    run((async, cubit) {
      failure = const NetworkException();
      network.add(false);
      async.flushMicrotasks();
      ran.clear();
      final states = <SyncStatus>[];
      cubit.stream.listen(states.add);

      async.elapse(const Duration(seconds: 20));

      expect(ran, ['first', 'first']);
      expect(states, isEmpty);
      expect(cubit.state, SyncStatus.offline);
    });
  });

  test('is reconnecting until the catch-up ends', () {
    run((async, cubit) {
      network.add(false);
      async.flushMicrotasks();
      gate = Completer();

      trigger.add(null);
      async.flushMicrotasks();
      expect(cubit.state, SyncStatus.reconnecting);

      gate!.complete();
      async.flushMicrotasks();
      expect(cubit.state, SyncStatus.online);
    });
  });

  test('is offline again when the catch-up cannot reach the server', () {
    run((async, cubit) {
      network.add(false);
      failure = const NetworkException();

      trigger.add(null);
      async.flushMicrotasks();

      expect(cubit.state, SyncStatus.offline);
    });
  });

  test('tries again when a newer request got through meanwhile', () {
    fakeAsync((async) {
      reset();
      final request = Completer<void>();
      var calls = 0;
      final cubit = SyncCubit(
        steps: [
          () => connectivity.track(
            () => ++calls == 1 ? request.future : Future.value(),
          ),
        ],
        connectivity: connectivity,
      );
      async.flushMicrotasks();

      unawaited(connectivity.track(() async {}));
      async.flushMicrotasks();
      request.completeError(const NetworkException());
      async.flushMicrotasks();

      expect(connectivity.status, ConnectivityStatus.online);
      expect(cubit.state, SyncStatus.online);

      async.elapse(SyncCubit.retryInterval);
      expect(calls, 2);

      async.elapse(const Duration(minutes: 1));
      expect(calls, 2);

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test('catches up after another request gets through', () {
    run((async, cubit) {
      network.add(false);
      async.flushMicrotasks();
      ran.clear();
      gate = Completer();

      connectivity.reportSuccess();
      async.flushMicrotasks();
      expect(cubit.state, SyncStatus.reconnecting);

      gate!.complete();
      async.flushMicrotasks();
      expect(ran, ['first', 'second']);
      expect(cubit.state, SyncStatus.online);
    });
  });

  test('a server error does not leave the app reconnecting', () {
    run((async, cubit) {
      network.add(false);
      async.flushMicrotasks();
      failure = const ServerException();

      connectivity.reportSuccess();
      async.flushMicrotasks();

      expect(cubit.state, SyncStatus.online);
    });
  });

  test('does nothing while paused and catches up on resume', () {
    run((async, cubit) {
      cubit.pause();
      network.add(false);
      ran.clear();
      trigger.add(null);
      async.elapse(const Duration(minutes: 1));
      expect(ran, isEmpty);

      cubit.resume();
      async.flushMicrotasks();

      expect(ran, ['first', 'second']);
      expect(cubit.state, SyncStatus.online);
    });
  });

  test('starts no further step once paused', () {
    run((async, cubit) {
      ran.clear();
      gate = Completer();
      trigger.add(null);
      async.flushMicrotasks();

      cubit.pause();
      gate!.complete();
      async.flushMicrotasks();

      expect(ran, ['first']);
    });
  });

  test('listens to its triggers only while not paused', () {
    fakeAsync((async) {
      reset();
      var listeners = 0;
      final cubit = SyncCubit(
        steps: [first],
        connectivity: connectivity,
        triggers: [
          () => StreamController<void>(
            onListen: () => listeners++,
            onCancel: () => listeners--,
          ).stream,
        ],
      );
      async.flushMicrotasks();
      expect(listeners, 1);

      // Paused twice and resumed twice, as nothing promises they pair up.
      cubit
        ..pause()
        ..pause();
      async.flushMicrotasks();
      expect(listeners, 0);

      cubit
        ..resume()
        ..resume();
      async.flushMicrotasks();
      expect(listeners, 1);

      unawaited(cubit.close());
      async.flushMicrotasks();
      expect(listeners, 0);
    });
  });

  test('stops retrying once closed', () {
    run((async, cubit) {
      failure = const NetworkException();
      network.add(false);
      unawaited(cubit.close());
      async.flushMicrotasks();
      ran.clear();

      async.elapse(const Duration(minutes: 1));
      trigger.add(null);
      async.flushMicrotasks();

      expect(ran, isEmpty);
    });
  });
}
