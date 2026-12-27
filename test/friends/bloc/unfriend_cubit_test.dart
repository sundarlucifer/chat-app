import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/bloc/unfriend_cubit.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';

void main() {
  const dana = FriendUser(id: '1', username: 'dana_k', displayName: 'Dana Kim');

  late MockFriendsRepository friends;

  setUp(() {
    friends = MockFriendsRepository();
    when(() => friends.unfriend(dana)).thenAnswer((_) async {});
  });

  UnfriendCubit build() => UnfriendCubit(friends, dana);

  blocTest<UnfriendCubit, UnfriendState>(
    'unfriends',
    build: build,
    act: (cubit) => cubit.unfriend(),
    expect: () => const [UnfriendInProgress(), UnfriendDone()],
  );

  for (final (error, kind) in [
    (const NetworkException(), AppErrorKind.network),
    (const ServerException(), AppErrorKind.unexpected),
  ]) {
    blocTest<UnfriendCubit, UnfriendState>(
      'reports a ${kind.name} failure',
      setUp: () =>
          when(() => friends.unfriend(dana))
              .thenAnswer((_) async => throw error),
      build: build,
      act: (cubit) => cubit.unfriend(),
      expect: () => [const UnfriendInProgress(), UnfriendFailed(kind)],
    );
  }

  blocTest<UnfriendCubit, UnfriendState>(
    'asks once while running, and not again once done',
    build: build,
    act: (cubit) async {
      await Future.wait([cubit.unfriend(), cubit.unfriend()]);
      await cubit.unfriend();
    },
    verify: (_) => verify(() => friends.unfriend(dana)).called(1),
  );

  blocTest<UnfriendCubit, UnfriendState>(
    'back online forgets a network failure',
    build: build,
    seed: () => const UnfriendFailed(AppErrorKind.network),
    act: (cubit) => cubit.reconnected(),
    expect: () => const [UnfriendIdle()],
  );

  blocTest<UnfriendCubit, UnfriendState>(
    'back online keeps an unexpected failure',
    build: build,
    seed: () => const UnfriendFailed(AppErrorKind.unexpected),
    act: (cubit) => cubit.reconnected(),
    expect: () => const <UnfriendState>[],
  );

  test('a result after closing is dropped', () async {
    final answer = Completer<void>();
    when(() => friends.unfriend(dana)).thenAnswer((_) => answer.future);
    final cubit = build();

    final running = cubit.unfriend();
    await cubit.close();
    answer.complete();

    await expectLater(running, completes);
  });
}
