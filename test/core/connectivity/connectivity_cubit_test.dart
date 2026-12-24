import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ConnectivityRepository repository;

  setUp(() {
    repository = ConnectivityRepository(hasNetwork: const Stream.empty());
  });

  tearDown(() => repository.dispose());

  test('starts with the current status of the repository', () async {
    repository.reportFailure(const NetworkException());

    final cubit = ConnectivityCubit(repository);

    expect(cubit.state, ConnectivityStatus.offline);
    await cubit.close();
  });

  blocTest<ConnectivityCubit, ConnectivityStatus>(
    'follows the repository',
    build: () => ConnectivityCubit(repository),
    act: (_) => repository
      ..reportFailure(const NetworkException())
      ..reportSuccess(),
    expect: () => [ConnectivityStatus.offline, ConnectivityStatus.online],
  );

  blocTest<ConnectivityCubit, ConnectivityStatus>(
    'stops following once closed',
    build: () => ConnectivityCubit(repository),
    act: (cubit) async {
      await cubit.close();
      repository.reportFailure(const NetworkException());
    },
    expect: () => <ConnectivityStatus>[],
    errors: () => <Object>[],
  );
}
