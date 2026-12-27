import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/friends/bloc/friends_cubit.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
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

  setUp(() {
    friends = MockFriendsRepository();
    lists = StreamController<FriendLists?>();
    when(friends.watchLists).thenAnswer((_) => lists.stream);
    when(friends.refresh).thenAnswer((_) async {});
  });

  tearDown(() => lists.close());

  test('starts loading and fetches', () async {
    final cubit = FriendsCubit(friends);
    addTearDown(cubit.close);

    expect(cubit.state, const FriendsLoading());
    verify(friends.refresh).called(1);
  });

  blocTest<FriendsCubit, FriendsState>(
    'shows the lists once there is a cache, ignoring the unfetched one',
    build: () => FriendsCubit(friends),
    act: (_) => lists
      ..add(null)
      ..add(cached),
    expect: () => [const FriendsLoaded(cached)],
  );

  blocTest<FriendsCubit, FriendsState>(
    'fails when the first fetch fails with nothing cached',
    setUp: () =>
        when(friends.refresh)
            .thenAnswer((_) async => throw const NetworkException()),
    build: () => FriendsCubit(friends),
    act: (_) => lists.add(null),
    expect: () => [const FriendsLoadFailed(AppErrorKind.network)],
  );

  blocTest<FriendsCubit, FriendsState>(
    'keeps cached lists when a fetch fails',
    setUp: () => when(friends.refresh).thenAnswer((_) async {
      await pumpEventQueue();
      throw const NetworkException();
    }),
    build: () => FriendsCubit(friends),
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
    build: () => FriendsCubit(friends),
    act: (cubit) async {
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
    build: () => FriendsCubit(friends),
    act: (cubit) => cubit.retry(),
    expect: () => <FriendsState>[],
    verify: (_) => verify(friends.refresh).called(1),
  );
}
