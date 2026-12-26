import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/verify_email_cubit.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const email = 'maya@example.com';
  const code = '482913';
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.requestCode(any())).thenAnswer((_) async {});
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => true);
    when(() => auth.hasProfile()).thenAnswer((_) async => false);
  });

  /// Runs [body] with a cubit on a fake clock.
  void withCubit(void Function(FakeAsync, VerifyEmailCubit) body) {
    fakeAsync((async) {
      final cubit = VerifyEmailCubit(auth, email);
      body(async, cubit);
      unawaited(cubit.close());
      expect(async.pendingTimers, isEmpty);
    });
  }

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'a valid code leads to account details',
    build: () => VerifyEmailCubit(auth, email),
    act: (cubit) => cubit.submit(code),
    expect: () => const [
      VerifyEmailState(status: VerifyEmailStatus.submitting, resendIn: 60),
      VerifyEmailState(status: VerifyEmailStatus.verified, resendIn: 60),
    ],
    verify: (_) => verify(() => auth.verifyCode(email, code)).called(1),
  );

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'an account with a profile goes into the app',
    setUp: () => when(() => auth.hasProfile()).thenAnswer((_) async => true),
    build: () => VerifyEmailCubit(auth, email),
    act: (cubit) => cubit.submit(code),
    skip: 1,
    expect: () => const [
      VerifyEmailState(status: VerifyEmailStatus.finished, resendIn: 60),
    ],
  );

  blocTest<VerifyEmailCubit, VerifyEmailState>(
    'ignores an incomplete code',
    build: () => VerifyEmailCubit(auth, email),
    act: (cubit) => cubit.submit('48291'),
    expect: () => <VerifyEmailState>[],
  );

  test('a rejection within an hour of sending is a wrong code', () {
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);

    withCubit((async, cubit) {
      async.elapse(const Duration(hours: 1));
      unawaited(cubit.submit(code));
      async.flushMicrotasks();

      expect(cubit.state.status, VerifyEmailStatus.wrongCode);

      cubit.codeChanged();
      expect(cubit.state.status, VerifyEmailStatus.editing);
    });
  });

  test('a rejection more than an hour after sending is an expired code', () {
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);

    withCubit((async, cubit) {
      async.elapse(const Duration(hours: 1, seconds: 1));
      unawaited(cubit.submit(code));
      async.flushMicrotasks();

      expect(cubit.state.status, VerifyEmailStatus.expiredCode);
    });
  });

  for (final (status, age) in [
    (VerifyEmailStatus.wrongCode, Duration.zero),
    (VerifyEmailStatus.expiredCode, const Duration(hours: 1, seconds: 1)),
  ]) {
    test('ignores a submit while the status is ${status.name}', () {
      when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);

      withCubit((async, cubit) {
        async.elapse(age);
        unawaited(cubit.submit(code));
        async.flushMicrotasks();

        unawaited(cubit.submit(code));
        async.flushMicrotasks();

        expect(cubit.state.status, status);
        verify(() => auth.verifyCode(email, code)).called(1);

        cubit.codeChanged();
        unawaited(cubit.submit(code));
        async.flushMicrotasks();
        verify(() => auth.verifyCode(email, code)).called(1);
      });
    });
  }

  test('counts down 60 seconds before a resend is allowed', () {
    withCubit((async, cubit) {
      expect(cubit.state.resendIn, 60);
      async.elapse(const Duration(seconds: 15));
      expect(cubit.state.resendIn, 45);

      unawaited(cubit.resend());
      async.flushMicrotasks();
      verifyNever(() => auth.requestCode(any()));

      async.elapse(const Duration(seconds: 45));
      expect(cubit.state.resendIn, 0);
    });
  });

  test('a resend requests a code and restarts the countdown', () {
    withCubit((async, cubit) {
      async.elapse(const Duration(seconds: 60));
      unawaited(cubit.resend());
      async.flushMicrotasks();

      verify(() => auth.requestCode(email)).called(1);
      expect(
        cubit.state,
        const VerifyEmailState(status: VerifyEmailStatus.resent, resendIn: 60),
      );
      async.elapse(const Duration(seconds: 1));
      expect(cubit.state.resendIn, 59);
    });
  });

  test('a resend restarts the time the code expires from', () {
    when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => false);

    withCubit((async, cubit) {
      async.elapse(const Duration(hours: 2));
      unawaited(cubit.resend());
      async.elapse(const Duration(minutes: 1));
      unawaited(cubit.submit(code));
      async.flushMicrotasks();

      expect(cubit.state.status, VerifyEmailStatus.wrongCode);
    });
  });

  test('retries whichever request failed', () {
    when(() => auth.requestCode(any())).thenThrow(const NetworkException());

    withCubit((async, cubit) {
      async.elapse(const Duration(seconds: 60));
      unawaited(cubit.resend());
      async.flushMicrotasks();

      expect(cubit.state.status, VerifyEmailStatus.failed);
      expect(cubit.state.failure, AppErrorKind.network);
      // A failed send starts no countdown.
      expect(cubit.state.resendIn, 0);

      when(() => auth.requestCode(any())).thenAnswer((_) async {});
      unawaited(cubit.retry(''));
      async.flushMicrotasks();
      expect(cubit.state.status, VerifyEmailStatus.resent);

      when(() => auth.verifyCode(any(), any()))
          .thenThrow(const NetworkException());
      unawaited(cubit.submit(code));
      async.flushMicrotasks();
      when(() => auth.verifyCode(any(), any())).thenAnswer((_) async => true);
      unawaited(cubit.retry(code));
      async.flushMicrotasks();
      expect(cubit.state.status, VerifyEmailStatus.verified);
    });
  });

  test('does not spend the code twice when the profile check fails', () {
    when(() => auth.hasProfile()).thenThrow(const NetworkException());

    withCubit((async, cubit) {
      unawaited(cubit.submit(code));
      async.flushMicrotasks();
      expect(cubit.state.status, VerifyEmailStatus.failed);

      when(() => auth.hasProfile()).thenAnswer((_) async => false);
      unawaited(cubit.retry(code));
      async.flushMicrotasks();

      expect(cubit.state.status, VerifyEmailStatus.verified);
      verify(() => auth.verifyCode(email, code)).called(1);
    });
  });
}
