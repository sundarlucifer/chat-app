import 'dart:async';

import 'package:chat_app/push/bloc/in_app_notification_cubit.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/incoming_pushes.dart';

void main() {
  final first = messagePush(text: 'first');
  final second = messagePush(text: 'second');
  final third = messagePush(text: 'third');

  late StreamController<IncomingPush> pushes;
  late Set<IncomingPush> refused;
  late InAppNotificationCubit cubit;

  /// Runs [body] on a fake clock, with a cubit that listens to [pushes].
  void run(void Function(FakeAsync) body) => fakeAsync((async) {
    pushes = StreamController(sync: true);
    refused = {};
    cubit = InAppNotificationCubit(
      pushes: pushes.stream,
      canShow: (push) => !refused.contains(push),
    );
    body(async);
    unawaited(cubit.close());
    async.flushMicrotasks();
  });

  void after(FakeAsync async, int milliseconds) =>
      async.elapse(Duration(milliseconds: milliseconds));

  test('hides 4 seconds after it appears', () {
    run((async) {
      pushes.add(first);
      expect(cubit.state.push, first);

      after(async, 3999);
      expect(cubit.state.push, first);
      after(async, 1);
      expect(cubit.state.push, isNull);
    });
  });

  test('shows nothing that the account or screen refuses', () {
    run((async) {
      refused.add(first);

      pushes.add(first);

      expect(cubit.state.push, isNull);
    });
  });

  test('a newer one replaces it and restarts the time', () {
    run((async) {
      pushes.add(first);
      after(async, 3000);

      pushes.add(second);

      expect(cubit.state.push, second);
      expect(cubit.state.serial, 2);
      after(async, 3999);
      expect(cubit.state.push, second);
      after(async, 1);
      expect(cubit.state.push, isNull);
    });
  });

  test('an equal one counts as a new one', () {
    run((async) {
      pushes
        ..add(first)
        ..add(first);

      expect(cubit.state.serial, 2);
    });
  });

  test('a touch pauses the time, and release restarts all of it', () {
    run((async) {
      pushes.add(first);
      after(async, 3000);
      cubit.touch();
      after(async, 60000);
      expect(cubit.state.push, first);

      cubit.release();

      after(async, 3999);
      expect(cubit.state.push, first);
      after(async, 1);
      expect(cubit.state.push, isNull);
    });
  });

  test('holds only the newest during a touch, shown on release', () {
    run((async) {
      pushes.add(first);
      cubit.touch();
      pushes
        ..add(second)
        ..add(third);
      expect(cubit.state.push, first);

      cubit.release();

      expect(cubit.state.push, third);
      after(async, 4000);
      expect(cubit.state.push, isNull);
    });
  });

  test('shows the held one after a dismissal', () {
    run((async) {
      pushes.add(first);
      cubit.touch();
      pushes.add(second);

      cubit.dismiss();

      expect(cubit.state.push, second);
      cubit.dismiss();
      expect(cubit.state.push, isNull);
    });
  });

  test('a tap drops the held one', () {
    run((async) {
      pushes.add(first);
      cubit.touch();
      pushes.add(second);

      cubit
        ..open()
        ..release();

      expect(cubit.state.push, isNull);
    });
  });

  test('hides on a screen that would not show it', () {
    run((async) {
      pushes.add(first);
      cubit.screenChanged();
      expect(cubit.state.push, first);

      refused.add(first);
      cubit.screenChanged();

      expect(cubit.state.push, isNull);
    });
  });

  test('drops a held one that the new screen would not show', () {
    run((async) {
      pushes.add(first);
      cubit.touch();
      pushes.add(second);
      refused.add(second);

      cubit
        ..screenChanged()
        ..release();

      expect(cubit.state.push, first);
    });
  });

  test('keeps a held one that the new screen would show', () {
    run((async) {
      pushes.add(first);
      cubit.touch();
      pushes.add(second);
      refused.add(first);

      cubit.screenChanged();

      expect(cubit.state.push, second);
    });
  });

  test('hides with the app, and shows nothing until it is back', () {
    run((async) {
      pushes.add(first);
      cubit.touch();
      pushes.add(second);

      cubit
        ..appVisibilityChanged(false)
        ..release();
      expect(cubit.state.push, isNull);
      pushes.add(third);
      expect(cubit.state.push, isNull);

      cubit.appVisibilityChanged(true);
      pushes.add(third);
      expect(cubit.state.push, third);
    });
  });

  test('with no timeout it stays until dismissed or replaced', () {
    run((async) {
      cubit.timeoutChanged(false);
      pushes.add(first);
      after(async, 60000);
      expect(cubit.state.push, first);

      cubit.timeoutChanged(true);
      after(async, 4000);
      expect(cubit.state.push, isNull);
    });
  });
}
