import 'dart:async';

import 'package:chat_app/auth/bloc/reset_password_cubit.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const email = 'maya@example.com';
  const code = '482913';
  const password = 'new-password';
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.requestResetCode(any())).thenAnswer((_) async {});
    when(() => auth.verifyResetCode(any(), any()))
        .thenAnswer((_) async => true);
    when(() => auth.setPassword(any())).thenAnswer((_) async {});
    when(() => auth.hasProfile()).thenAnswer((_) async => true);
  });

  /// Runs [body] with a cubit on a fake clock.
  void withCubit(void Function(FakeAsync, ResetPasswordCubit) body) {
    fakeAsync((async) {
      final cubit = ResetPasswordCubit(auth, email);
      body(async, cubit);
      unawaited(cubit.close());
      expect(async.pendingTimers, isEmpty);
    });
  }

  void submit(
    FakeAsync async,
    ResetPasswordCubit cubit, {
    String code = code,
    String password = password,
  }) {
    unawaited(cubit.submit(code: code, password: password));
    async.flushMicrotasks();
  }

  test('verifies the code, then sets the password, into the app', () {
    withCubit((async, cubit) {
      submit(async, cubit);

      expect(cubit.state.status, ResetPasswordStatus.finished);
      verifyInOrder([
        () => auth.verifyResetCode(email, code),
        () => auth.setPassword(password),
        () => auth.hasProfile(),
      ]);
    });
  });

  test('an account without a profile goes to account details', () {
    when(() => auth.hasProfile()).thenAnswer((_) async => false);
    withCubit((async, cubit) {
      submit(async, cubit);

      expect(cubit.state.status, ResetPasswordStatus.unfinished);
    });
  });

  test('ignores an incomplete code', () {
    withCubit((async, cubit) {
      submit(async, cubit, code: '48291');

      expect(cubit.state.status, ResetPasswordStatus.editing);
      verifyNever(() => auth.verifyResetCode(any(), any()));
    });
  });

  for (final (name, weak, error) in [
    ('short', 'seven77', PasswordError.tooShort),
    ('long', 'a' * 73, PasswordError.tooLong),
  ]) {
    test('a too $name password is flagged without spending the code', () {
      withCubit((async, cubit) {
        submit(async, cubit, password: weak);

        expect(cubit.state.passwordError, error);
        verifyNever(() => auth.verifyResetCode(any(), any()));

        cubit.passwordChanged();
        expect(cubit.state.passwordError, isNull);
      });
    });
  }

  test('a rejected code is not sent again until it is edited', () {
    when(() => auth.verifyResetCode(any(), any()))
        .thenAnswer((_) async => false);
    withCubit((async, cubit) {
      submit(async, cubit);
      expect(cubit.state.status, ResetPasswordStatus.badCode);
      verifyNever(() => auth.setPassword(any()));

      // Editing the password leaves the code rejected.
      cubit.passwordChanged();
      submit(async, cubit);
      expect(cubit.state.status, ResetPasswordStatus.badCode);
      verify(() => auth.verifyResetCode(any(), any())).called(1);

      cubit.codeChanged();
      submit(async, cubit);
      verify(() => auth.verifyResetCode(any(), any())).called(1);
    });
  });

  test('retrying after the code was accepted does not verify it again', () {
    when(() => auth.setPassword(any())).thenThrow(const NetworkException());
    withCubit((async, cubit) {
      submit(async, cubit);
      expect(cubit.state.status, ResetPasswordStatus.failed);
      expect(cubit.state.failure, AppErrorKind.network);
      expect(cubit.state.codeAccepted, isTrue);

      when(() => auth.setPassword(any())).thenAnswer((_) async {});
      unawaited(cubit.retry(code: code, password: password));
      async.flushMicrotasks();

      expect(cubit.state.status, ResetPasswordStatus.finished);
      verify(() => auth.verifyResetCode(any(), any())).called(1);
    });
  });

  test('a failure to verify is reported', () {
    when(() => auth.verifyResetCode(any(), any()))
        .thenThrow(const ServerException());
    withCubit((async, cubit) {
      submit(async, cubit);

      expect(cubit.state.failure, AppErrorKind.unexpected);
      expect(cubit.state.codeAccepted, isFalse);
    });
  });

  test('a code can be resent after the 60 s countdown', () {
    withCubit((async, cubit) {
      expect(cubit.state.resendIn, 60);
      unawaited(cubit.resend());
      verifyNever(() => auth.requestResetCode(any()));

      async.elapse(const Duration(seconds: 60));
      expect(cubit.state.resendIn, 0);
      unawaited(cubit.resend());
      async.flushMicrotasks();

      expect(cubit.state.status, ResetPasswordStatus.resent);
      expect(cubit.state.resendIn, 60);
      verify(() => auth.requestResetCode(email)).called(1);
    });
  });

  test('retrying a failed resend resends', () {
    when(() => auth.requestResetCode(any()))
        .thenThrow(const NetworkException());
    withCubit((async, cubit) {
      async.elapse(const Duration(seconds: 60));
      unawaited(cubit.resend());
      async.flushMicrotasks();
      expect(cubit.state.failure, AppErrorKind.network);

      unawaited(cubit.retry(code: '', password: ''));
      async.flushMicrotasks();

      verify(() => auth.requestResetCode(email)).called(2);
    });
  });
}
