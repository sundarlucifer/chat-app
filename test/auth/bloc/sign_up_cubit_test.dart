import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/sign_up_cubit.dart';
import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const email = 'maya@example.com';
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.isEmailRegistered(any())).thenAnswer((_) async => false);
    when(() => auth.requestCode(any())).thenAnswer((_) async {});
  });

  for (final invalid in [
    '',
    'maya',
    'maya@',
    '@example.com',
    'a b@c.co',
    'maya@example',
    'maya@example.com.',
    'maya@example.com,',
    'maya@example..com',
    'maya@.example.com',
    'maya.@example.com',
    '.maya@example.com',
    'ma..ya@example.com',
  ]) {
    blocTest<SignUpCubit, SignUpState>(
      '"$invalid" is rejected with no network call',
      build: () => SignUpCubit(auth),
      act: (cubit) => cubit.submit(invalid),
      expect: () => [const SignUpEditing(invalidEmail: true)],
      verify: (_) => verifyZeroInteractions(auth),
    );
  }

  blocTest<SignUpCubit, SignUpState>(
    'an unregistered email gets one code',
    build: () => SignUpCubit(auth),
    act: (cubit) => cubit.submit(' $email '),
    expect: () => [const SignUpSubmitting(), const SignUpCodeRequested(email)],
    verify: (_) => verify(() => auth.requestCode(email)).called(1),
  );

  for (final valid in [
    'maya+x@example.com',
    "m.o'brien@mail.example-site.co.uk",
  ]) {
    blocTest<SignUpCubit, SignUpState>(
      '"$valid" is accepted',
      build: () => SignUpCubit(auth),
      act: (cubit) => cubit.submit(valid),
      expect: () => [const SignUpSubmitting(), SignUpCodeRequested(valid)],
    );
  }

  blocTest<SignUpCubit, SignUpState>(
    'an email the server rejects shows the inline error',
    setUp: () =>
        when(() => auth.requestCode(any()))
            .thenThrow(const InvalidEmailException()),
    build: () => SignUpCubit(auth),
    act: (cubit) => cubit.submit(email),
    expect: () => [
      const SignUpSubmitting(),
      const SignUpEditing(invalidEmail: true),
    ],
  );

  blocTest<SignUpCubit, SignUpState>(
    'a registered email gets no code',
    setUp: () =>
        when(() => auth.isEmailRegistered(any())).thenAnswer((_) async => true),
    build: () => SignUpCubit(auth),
    act: (cubit) => cubit.submit(email),
    expect: () => [const SignUpSubmitting(), const SignUpEmailRegistered()],
    verify: (_) => verifyNever(() => auth.requestCode(any())),
  );

  blocTest<SignUpCubit, SignUpState>(
    'no connection is offline',
    setUp: () =>
        when(() => auth.isEmailRegistered(any()))
            .thenThrow(const NetworkException()),
    build: () => SignUpCubit(auth),
    act: (cubit) => cubit.submit(email),
    expect: () => [
      const SignUpSubmitting(),
      const SignUpFailed(AppErrorKind.network),
    ],
  );

  blocTest<SignUpCubit, SignUpState>(
    'a failed code request is a server error',
    setUp: () =>
        when(() => auth.requestCode(any())).thenThrow(const ServerException()),
    build: () => SignUpCubit(auth),
    act: (cubit) => cubit.submit(email),
    expect: () => [
      const SignUpSubmitting(),
      const SignUpFailed(AppErrorKind.unexpected),
    ],
  );

  blocTest<SignUpCubit, SignUpState>(
    'ignores a second submit while submitting',
    build: () => SignUpCubit(auth),
    act: (cubit) => Future.wait([cubit.submit(email), cubit.submit(email)]),
    verify: (_) => verify(() => auth.requestCode(email)).called(1),
  );

  blocTest<SignUpCubit, SignUpState>(
    'editing the email clears the error',
    build: () => SignUpCubit(auth),
    seed: () => const SignUpEmailRegistered(),
    act: (cubit) => cubit.emailChanged(),
    expect: () => [const SignUpEditing()],
  );

  blocTest<SignUpCubit, SignUpState>(
    'editing does not interrupt a submit',
    build: () => SignUpCubit(auth),
    seed: () => const SignUpSubmitting(),
    act: (cubit) => cubit.emailChanged(),
    expect: () => <SignUpState>[],
  );
}
