import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/auth/bloc/forgot_password_cubit.dart';
import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const email = 'maya@example.com';
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.requestResetCode(any())).thenAnswer((_) async {});
  });

  blocTest<ForgotPasswordCubit, ForgotPasswordState>(
    'requests a reset code for the trimmed email',
    build: () => ForgotPasswordCubit(auth),
    act: (cubit) => cubit.submit(' $email '),
    expect: () => const [
      ForgotPasswordSubmitting(),
      ForgotPasswordCodeRequested(email),
    ],
    verify: (_) => verify(() => auth.requestResetCode(email)).called(1),
  );

  blocTest<ForgotPasswordCubit, ForgotPasswordState>(
    'flags a malformed email without asking the server',
    build: () => ForgotPasswordCubit(auth),
    act: (cubit) => cubit.submit('maya@'),
    expect: () => const [ForgotPasswordEditing(invalidEmail: true)],
    verify: (_) => verifyNever(() => auth.requestResetCode(any())),
  );

  blocTest<ForgotPasswordCubit, ForgotPasswordState>(
    'flags an email the server rejects',
    setUp: () =>
        when(() => auth.requestResetCode(any()))
            .thenThrow(const InvalidEmailException()),
    build: () => ForgotPasswordCubit(auth),
    act: (cubit) => cubit.submit(email),
    skip: 1,
    expect: () => const [ForgotPasswordEditing(invalidEmail: true)],
  );

  blocTest<ForgotPasswordCubit, ForgotPasswordState>(
    'reports no connection, and editing clears it',
    setUp: () =>
        when(() => auth.requestResetCode(any()))
            .thenThrow(const NetworkException()),
    build: () => ForgotPasswordCubit(auth),
    act: (cubit) async {
      await cubit.submit(email);
      cubit.emailChanged();
    },
    skip: 1,
    expect: () => const [
      ForgotPasswordFailed(AppErrorKind.network),
      ForgotPasswordEditing(),
    ],
  );
}
