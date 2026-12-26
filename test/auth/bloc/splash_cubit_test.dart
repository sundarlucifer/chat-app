import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/splash_cubit.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
  });

  blocTest<SplashCubit, SplashState>(
    'no session is signed out',
    setUp: () => when(() => auth.signedInEmail).thenReturn(null),
    build: () => SplashCubit(auth),
    act: (cubit) => cubit.check(),
    expect: () => [SplashState.signedOut],
    verify: (_) => verifyNever(auth.hasProfile),
  );

  blocTest<SplashCubit, SplashState>(
    'a session with a profile is finished',
    setUp: () => when(auth.hasProfile).thenAnswer((_) async => true),
    build: () => SplashCubit(auth),
    act: (cubit) => cubit.check(),
    expect: () => [SplashState.finished],
  );

  blocTest<SplashCubit, SplashState>(
    'a session without a profile is unfinished',
    setUp: () => when(auth.hasProfile).thenAnswer((_) async => false),
    build: () => SplashCubit(auth),
    act: (cubit) => cubit.check(),
    expect: () => [SplashState.unfinished],
  );

  blocTest<SplashCubit, SplashState>(
    'a session that cannot be checked is unfinished',
    setUp: () =>
        when(auth.hasProfile)
            .thenAnswer((_) async => throw const NetworkException()),
    build: () => SplashCubit(auth),
    act: (cubit) => cubit.check(),
    expect: () => [SplashState.unfinished],
  );
}
