import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/login_cubit.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  late MockAuthRepository auth;

  Future<bool> logIn() => auth.logIn('maya@example.com', 'correct horse');

  Future<void> submit(LoginCubit cubit) =>
      cubit.submit(email: ' maya@example.com ', password: 'correct horse');

  setUp(() {
    auth = MockAuthRepository();
    when(logIn).thenAnswer((_) async => true);
    when(auth.hasProfile).thenAnswer((_) async => true);
  });

  for (final finished in [true, false]) {
    blocTest<LoginCubit, LoginState>(
      'logs in to an account with finished: $finished',
      setUp: () => when(auth.hasProfile).thenAnswer((_) async => finished),
      build: () => LoginCubit(auth),
      act: submit,
      expect: () => [
        const LoginSubmitting(),
        LoginSucceeded(finished: finished),
      ],
    );
  }

  blocTest<LoginCubit, LoginState>(
    'shows wrong credentials and clears them on edit',
    setUp: () => when(logIn).thenAnswer((_) async => false),
    build: () => LoginCubit(auth),
    act: (cubit) async {
      await submit(cubit);
      cubit.edited();
    },
    expect: () => const [
      LoginSubmitting(),
      LoginEditing(invalidCredentials: true),
      LoginEditing(),
    ],
  );

  blocTest<LoginCubit, LoginState>(
    'reports being offline without signing out',
    setUp: () =>
        when(logIn).thenAnswer((_) async => throw const NetworkException()),
    build: () => LoginCubit(auth),
    act: submit,
    expect: () => const [LoginSubmitting(), LoginFailed(AppErrorKind.network)],
    verify: (_) => verifyNever(auth.signOutLocally),
  );

  blocTest<LoginCubit, LoginState>(
    'does not stay half signed in when the profile check fails',
    setUp: () =>
        when(auth.hasProfile)
            .thenAnswer((_) async => throw const ServerException()),
    build: () => LoginCubit(auth),
    act: submit,
    expect: () => const [
      LoginSubmitting(),
      LoginFailed(AppErrorKind.unexpected),
    ],
    verify: (_) => verify(auth.signOutLocally).called(1),
  );
}
