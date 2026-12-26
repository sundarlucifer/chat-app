import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/account_details_cubit.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    answer(auth, true);
  });

  Future<void> submit(
    AccountDetailsCubit cubit, {
    String password = 'correct horse',
    String displayName = 'Maya',
    String username = 'maya_p',
  }) => cubit.submit(
    password: password,
    displayName: displayName,
    username: username,
  );

  void verifyNoRequest() => verifyNever(
    () => auth.completeSignUp(
      password: any(named: 'password'),
      displayName: any(named: 'displayName'),
      username: any(named: 'username'),
    ),
  );

  for (final username in ['ab', 'a' * 21, 'maya.p', 'maya p', 'mayé']) {
    blocTest<AccountDetailsCubit, AccountDetailsState>(
      'rejects the username "$username" without a request',
      build: () => AccountDetailsCubit(auth),
      act: (cubit) => submit(cubit, username: username),
      expect: () => const [AccountDetailsEditing(invalidUsername: true)],
      verify: (_) => verifyNoRequest(),
    );
  }

  for (final name in ['', '   ', 'a' * 31]) {
    blocTest<AccountDetailsCubit, AccountDetailsState>(
      'rejects the display name "$name" without a request',
      build: () => AccountDetailsCubit(auth),
      act: (cubit) => submit(cubit, displayName: name),
      expect: () => const [AccountDetailsEditing(invalidDisplayName: true)],
      verify: (_) => verifyNoRequest(),
    );
  }

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'rejects a short password and reports every field at once',
    build: () => AccountDetailsCubit(auth),
    act: (cubit) =>
        submit(cubit, password: '1234567', displayName: '', username: ''),
    expect: () => const [
      AccountDetailsEditing(
        passwordError: PasswordError.tooShort,
        invalidDisplayName: true,
        invalidUsername: true,
      ),
    ],
    verify: (_) => verifyNoRequest(),
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'rejects a password the server cannot hash',
    build: () => AccountDetailsCubit(auth),
    act: (cubit) => submit(cubit, password: 'a' * 73),
    expect: () => const [
      AccountDetailsEditing(passwordError: PasswordError.tooLong),
    ],
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'sends a lowercased username and a trimmed name, counted in code points',
    build: () => AccountDetailsCubit(auth),
    // 30 code points, 60 UTF-16 units.
    act: (cubit) =>
        submit(cubit, displayName: ' ${'😀' * 30} ', username: 'Maya_P'),
    expect: () => const [AccountDetailsSubmitting(), AccountDetailsCompleted()],
    verify: (_) => verify(
      () => auth.completeSignUp(
        password: 'correct horse',
        displayName: '😀' * 30,
        username: 'maya_p',
      ),
    ).called(1),
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'a taken username has its own state, and another name finishes',
    setUp: () => answer(auth, false),
    build: () => AccountDetailsCubit(auth),
    act: (cubit) async {
      await submit(cubit);
      cubit.usernameChanged();
      answer(auth, true);
      await submit(cubit, username: 'maya_2');
    },
    expect: () => const [
      AccountDetailsSubmitting(),
      AccountDetailsEditing(usernameTaken: true),
      AccountDetailsEditing(),
      AccountDetailsSubmitting(),
      AccountDetailsCompleted(),
    ],
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'editing a field clears only its error',
    build: () => AccountDetailsCubit(auth),
    act: (cubit) async {
      await submit(cubit, password: '', displayName: '', username: '');
      cubit
        ..passwordChanged()
        ..displayNameChanged()
        ..usernameChanged();
    },
    skip: 1,
    expect: () => const [
      AccountDetailsEditing(invalidDisplayName: true, invalidUsername: true),
      AccountDetailsEditing(invalidUsername: true),
      AccountDetailsEditing(),
    ],
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'reports being offline',
    setUp: () => when(
      () => auth.completeSignUp(
        password: any(named: 'password'),
        displayName: any(named: 'displayName'),
        username: any(named: 'username'),
      ),
    ).thenThrow(const NetworkException()),
    build: () => AccountDetailsCubit(auth),
    act: submit,
    expect: () => const [
      AccountDetailsSubmitting(),
      AccountDetailsFailed(AppErrorKind.network),
    ],
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'signs out to use a different email',
    build: () => AccountDetailsCubit(auth),
    act: (cubit) => cubit.useDifferentEmail(),
    expect: () => const [AccountDetailsAbandoned()],
    verify: (_) => verify(() => auth.signOutLocally()).called(1),
  );

  blocTest<AccountDetailsCubit, AccountDetailsState>(
    'does not sign out while submitting',
    build: () => AccountDetailsCubit(auth),
    seed: () => const AccountDetailsSubmitting(),
    act: (cubit) => cubit.useDifferentEmail(),
    expect: () => <AccountDetailsState>[],
    verify: (_) => verifyNever(() => auth.signOutLocally()),
  );
}

void answer(MockAuthRepository auth, bool free) => when(
  () => auth.completeSignUp(
    password: any(named: 'password'),
    displayName: any(named: 'displayName'),
    username: any(named: 'username'),
  ),
).thenAnswer((_) async => free);
