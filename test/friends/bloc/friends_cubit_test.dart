import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/friends/bloc/friends_cubit.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';

void main() {
  const cached = FriendLists(
    friends: [
      FriendUser(id: 'id-1', username: 'dana_k', displayName: 'Dana Kim'),
    ],
  );

  late MockFriendsRepository friends;
  late StreamController<FriendLists?> lists;
  late ConnectivityRepository connectivity;

  setUp(() {
    friends = MockFriendsRepository();
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
    lists = StreamController<FriendLists?>();
    when(friends.watchLists).thenAnswer((_) => lists.stream);
    when(friends.refresh).thenAnswer((_) async {});
  });

  tearDown(() async {
    await lists.close();
    await connectivity.dispose();
  });

  test('fetches before the cache has been read', () async {
    final cubit = FriendsCubit(friends, connectivity);
    addTearDown(cubit.close);

    expect(cubit.state, const FriendsInitial());
    verify(friends.refresh).called(1);
  });

  blocTest<FriendsCubit, FriendsState>(
    'loads while the cache is unfetched, then shows the lists',
    build: () => FriendsCubit(friends, connectivity),
    act: (_) => lists
      ..add(null)
      ..add(cached),
    expect: () => [const FriendsLoading(), const FriendsLoaded(cached)],
  );

  blocTest<FriendsCubit, FriendsState>(
    'does not load when the lists are already cached',
    build: () => FriendsCubit(friends, connectivity),
    act: (_) => lists.add(cached),
    expect: () => [const FriendsLoaded(cached)],
  );

  test('fails when the first fetch fails with nothing cached', () async {
    final fetch = Completer<void>();
    when(friends.refresh).thenAnswer((_) => fetch.future);
    final cubit = FriendsCubit(friends, connectivity);
    addTearDown(cubit.close);

    lists.add(null);
    await pumpEventQueue();
    expect(cubit.state, const FriendsLoading());

    fetch.completeError(const NetworkException());
    await pumpEventQueue();
    expect(cubit.state, const FriendsLoadFailed(AppErrorKind.network));
  });

  blocTest<FriendsCubit, FriendsState>(
    'waits for the cache before reporting a failed fetch',
    setUp: () =>
        when(friends.refresh)
            .thenAnswer((_) async => throw const NetworkException()),
    build: () => FriendsCubit(friends, connectivity),
    act: (_) async {
      await pumpEventQueue();
      lists.add(null);
    },
    expect: () => [const FriendsLoadFailed(AppErrorKind.network)],
  );

  blocTest<FriendsCubit, FriendsState>(
    'shows the cache read after a failed fetch, without an error',
    setUp: () =>
        when(friends.refresh)
            .thenAnswer((_) async => throw const NetworkException()),
    build: () => FriendsCubit(friends, connectivity),
    act: (_) async {
      await pumpEventQueue();
      lists.add(cached);
    },
    expect: () => [const FriendsLoaded(cached)],
  );

  blocTest<FriendsCubit, FriendsState>(
    'keeps cached lists when a fetch fails',
    setUp: () => when(friends.refresh).thenAnswer((_) async {
      await pumpEventQueue();
      throw const NetworkException();
    }),
    build: () => FriendsCubit(friends, connectivity),
    act: (_) => lists.add(cached),
    wait: Duration.zero,
    expect: () => [const FriendsLoaded(cached)],
  );

  blocTest<FriendsCubit, FriendsState>(
    'tries again after a failure',
    setUp: () {
      var calls = 0;
      when(friends.refresh).thenAnswer((_) async {
        if (calls++ == 0) throw const NetworkException();
        lists.add(cached);
      });
    },
    build: () => FriendsCubit(friends, connectivity),
    act: (cubit) async {
      lists.add(null);
      await pumpEventQueue();
      cubit.retry();
    },
    expect: () => [
      const FriendsLoadFailed(AppErrorKind.network),
      const FriendsLoading(),
      const FriendsLoaded(cached),
    ],
  );

  blocTest<FriendsCubit, FriendsState>(
    'retry does nothing unless the load failed',
    build: () => FriendsCubit(friends, connectivity),
    act: (cubit) => cubit.retry(),
    expect: () => <FriendsState>[],
    verify: (_) => verify(friends.refresh).called(1),
  );

  test('keeps trying the server while offline', () {
    fakeAsync((async) {
      final cubit = FriendsCubit(friends, connectivity);
      connectivity.reportFailure(const NetworkException());
      async.elapse(FriendsCubit.retryInterval * 2);
      verify(friends.refresh).called(3);

      connectivity.reportSuccess();
      async.elapse(FriendsCubit.retryInterval * 2);
      verifyNever(friends.refresh);
      unawaited(cubit.close());
    });
  });

  test('does not retry while a fetch is still running', () {
    fakeAsync((async) {
      when(friends.refresh).thenAnswer((_) => Completer<void>().future);
      final cubit = FriendsCubit(friends, connectivity);
      connectivity.reportFailure(const NetworkException());
      async.elapse(FriendsCubit.retryInterval * 2);
      verify(friends.refresh).called(1);
      unawaited(cubit.close());
    });
  });
}
