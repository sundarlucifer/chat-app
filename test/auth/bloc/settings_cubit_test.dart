import 'dart:async';

import 'package:chat_app/auth/bloc/settings_cubit.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  const maya = Profile(username: 'maya_p', displayName: 'Maya Patel');
  const renamed = Profile(username: 'maya_p', displayName: 'Maya P.');

  late MockAuthRepository auth;
  late ConnectivityRepository connectivity;
  late StreamController<Profile?> cache;

  setUp(() {
    auth = MockAuthRepository();
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    cache = StreamController<Profile?>();
    when(auth.watchProfile).thenAnswer((_) => cache.stream);
    when(auth.refreshProfile).thenAnswer((_) async {});
    when(() => auth.updateDisplayName(any())).thenAnswer((_) async {});
  });

  tearDown(() => connectivity.dispose());

  Future<SettingsCubit> loaded() async {
    final cubit = SettingsCubit(auth, connectivity);
    addTearDown(cubit.close);
    cache.add(maya);
    await pumpEventQueue();
    return cubit;
  }

  test('shows the cached profile and refreshes it', () async {
    final cubit = await loaded();

    expect(cubit.state, const SettingsLoaded(maya));
    verify(auth.refreshProfile).called(1);
  });

  test('follows the cache', () async {
    final cubit = await loaded();

    cache.add(renamed);
    await pumpEventQueue();

    expect(cubit.state, const SettingsLoaded(renamed));
  });

  test('a failed refresh leaves the cached profile showing', () async {
    final refresh = Completer<void>();
    when(auth.refreshProfile).thenAnswer((_) => refresh.future);
    final cubit = await loaded();

    refresh.completeError(const ServerException());
    await pumpEventQueue();

    expect(cubit.state, const SettingsLoaded(maya));
  });

  test('with nothing cached, a failed fetch can be retried', () async {
    when(auth.refreshProfile).thenThrow(const ServerException());
    final cubit = SettingsCubit(auth, connectivity);
    addTearDown(cubit.close);
    await pumpEventQueue();
    expect(cubit.state, const SettingsLoadFailed(AppErrorKind.unexpected));

    when(auth.refreshProfile).thenAnswer((_) async => cache.add(maya));
    final states = expectLater(
      cubit.stream,
      emitsInOrder([const SettingsLoading(), const SettingsLoaded(maya)]),
    );
    await cubit.retry();

    await states;
  });

  for (final name in ['', '   ', 'a' * 31]) {
    test('"$name" is invalid as typed and is not saved', () async {
      final cubit = await loaded();

      cubit.nameChanged(name);
      expect(cubit.state, const SettingsLoaded(maya, invalidName: true));
      await cubit.save(name);

      verifyNever(() => auth.updateDisplayName(any()));
    });
  }

  test('30 code points after trimming are valid', () async {
    final cubit = await loaded();
    final name = '\u{1F600}' * 30;

    await cubit.save('  $name  ');

    verify(() => auth.updateDisplayName(name)).called(1);
  });

  test('saves the trimmed name', () async {
    final save = Completer<void>();
    when(() => auth.updateDisplayName(any())).thenAnswer((_) => save.future);
    final cubit = await loaded();

    final done = cubit.save(' Maya P. ');
    expect(cubit.state, const SettingsLoaded(maya, saving: true));
    // A second tap, or typing, while saving does nothing.
    await cubit.save('Other');
    cubit.nameChanged('');
    expect(cubit.state, const SettingsLoaded(maya, saving: true));
    save.complete();
    await done;

    expect(cubit.state, const SettingsLoaded(renamed));
    verify(() => auth.updateDisplayName('Maya P.')).called(1);
  });

  test('a failed save reports why, until the name is edited', () async {
    when(() => auth.updateDisplayName(any()))
        .thenThrow(const ServerException());
    final cubit = await loaded();

    await cubit.save('Maya P.');
    expect(
      cubit.state,
      const SettingsLoaded(maya, saveError: AppErrorKind.unexpected),
    );
    cubit.nameChanged('Maya Q.');

    expect(cubit.state, const SettingsLoaded(maya));
  });

  test('a result that arrives after closing is dropped', () async {
    final save = Completer<void>();
    when(() => auth.updateDisplayName(any())).thenAnswer((_) => save.future);
    final cubit = await loaded();

    final done = cubit.save('Maya P.');
    await cubit.close();
    save.complete();

    await expectLater(done, completes);
  });

  test('retries while offline, and stops once back online', () {
    fakeAsync((async) {
      final cubit = SettingsCubit(auth, connectivity);
      cache.add(maya);
      connectivity.reportFailure(const NetworkException());
      async.flushMicrotasks();
      clearInteractions(auth);

      async.elapse(SettingsCubit.retryInterval * 2);
      verify(auth.refreshProfile).called(2);

      connectivity.reportSuccess();
      async.elapse(SettingsCubit.retryInterval * 2);
      verifyNever(auth.refreshProfile);

      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test('coming back online drops a connection error', () async {
    when(() => auth.updateDisplayName(any())).thenAnswer((_) async {
      connectivity.reportFailure(const NetworkException());
      throw const NetworkException();
    });
    final cubit = await loaded();
    await cubit.save('Maya P.');
    expect(
      cubit.state,
      const SettingsLoaded(maya, saveError: AppErrorKind.network),
    );

    connectivity.reportSuccess();
    await pumpEventQueue();

    expect(cubit.state, const SettingsLoaded(maya));
  });
}
