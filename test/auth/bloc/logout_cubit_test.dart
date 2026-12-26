import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/logout_cubit.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(auth.logOut).thenAnswer((_) async {});
    when(auth.logOutAnyway).thenAnswer((_) async {});
  });

  blocTest<LogoutCubit, LogoutState>(
    'logs out',
    build: () => LogoutCubit(auth),
    act: (cubit) => cubit.logOut(),
    expect: () => const [LoggingOut(), LoggedOut()],
    verify: (_) => verifyNever(auth.logOutAnyway),
  );

  for (final (error, kind) in const [
    (NetworkException(), AppErrorKind.network),
    (ServerException(), AppErrorKind.unexpected),
  ]) {
    blocTest<LogoutCubit, LogoutState>(
      'reports a ${kind.name} failure',
      setUp: () => when(auth.logOut).thenThrow(error),
      build: () => LogoutCubit(auth),
      act: (cubit) => cubit.logOut(),
      expect: () => [const LoggingOut(), LogoutFailed(kind)],
    );
  }

  blocTest<LogoutCubit, LogoutState>(
    'logs out anyway after a failure',
    build: () => LogoutCubit(auth),
    seed: () => const LogoutFailed(AppErrorKind.network),
    act: (cubit) => cubit.logOutAnyway(),
    expect: () => const [LoggingOut(), LoggedOut()],
    verify: (_) => verifyNever(auth.logOut),
  );

  blocTest<LogoutCubit, LogoutState>(
    'reports a failure to wipe',
    setUp: () => when(auth.logOutAnyway).thenThrow(StateError('disk')),
    build: () => LogoutCubit(auth),
    act: (cubit) => cubit.logOutAnyway(),
    expect: () => const [LoggingOut(), LogoutFailed(AppErrorKind.unexpected)],
  );

  blocTest<LogoutCubit, LogoutState>(
    'reports a failure that left the account signed out',
    setUp: () {
      when(() => auth.signedInEmail).thenReturn(null);
      when(auth.logOut).thenThrow(StateError('disk'));
    },
    build: () => LogoutCubit(auth),
    act: (cubit) => cubit.logOut(),
    expect: () => const [
      LoggingOut(),
      LogoutFailed(AppErrorKind.unexpected, signedOut: true),
    ],
  );

  blocTest<LogoutCubit, LogoutState>(
    'cancelling a failed log out goes back to idle',
    build: () => LogoutCubit(auth),
    seed: () => const LogoutFailed(AppErrorKind.network),
    act: (cubit) => cubit.cancel(),
    expect: () => const [LogoutIdle()],
  );

  test('ignores a second tap while logging out', () async {
    final done = Completer<void>();
    when(auth.logOut).thenAnswer((_) => done.future);
    final cubit = LogoutCubit(auth);
    addTearDown(cubit.close);

    final first = cubit.logOut();
    await cubit.logOut();
    done.complete();
    await first;

    verify(auth.logOut).called(1);
  });

  test('a log out that outlives the screen emits nothing', () async {
    final done = Completer<void>();
    when(auth.logOut).thenAnswer((_) => done.future);
    final cubit = LogoutCubit(auth);

    final pending = cubit.logOut();
    await cubit.close();
    done.complete();

    await expectLater(pending, completes);
  });
}
