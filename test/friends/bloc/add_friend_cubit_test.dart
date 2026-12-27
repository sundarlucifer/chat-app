import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/bloc/add_friend_cubit.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';

void main() {
  const dana = FoundUser(
    id: 'id-1',
    username: 'dana_k',
    displayName: 'Dana Kim',
    relation: FriendRelation.none,
  );

  late MockFriendsRepository friends;

  setUp(() {
    friends = MockFriendsRepository();
    when(() => friends.search(any())).thenAnswer((_) async => dana);
  });

  AddFriendCubit build() => AddFriendCubit(friends);

  blocTest<AddFriendCubit, AddFriendState>(
    'is typing while the field has a value and idle when it is cleared',
    build: build,
    act: (cubit) => cubit
      ..queryChanged('d')
      ..queryChanged(''),
    expect: () => const [AddFriendTyping(), AddFriendIdle()],
  );

  blocTest<AddFriendCubit, AddFriendState>(
    'searches "@Alex" as "alex"',
    build: build,
    act: (cubit) => cubit.search('@Alex'),
    expect: () => const [AddFriendSearching(), AddFriendFound(dana)],
    verify: (_) => verify(() => friends.search('alex')).called(1),
  );

  for (final input in ['ab', 'a' * 21, 'dana.k', 'dana k', '@@', 'é_abc']) {
    blocTest<AddFriendCubit, AddFriendState>(
      'rejects "$input" without a call',
      build: build,
      act: (cubit) => cubit.search(input),
      expect: () => const [AddFriendInvalid()],
      verify: (_) => verifyNever(() => friends.search(any())),
    );
  }

  blocTest<AddFriendCubit, AddFriendState>(
    'stays idle when nothing is submitted',
    build: build,
    act: (cubit) => cubit.search(''),
    expect: () => const <AddFriendState>[],
    verify: (_) => verifyNever(() => friends.search(any())),
  );

  blocTest<AddFriendCubit, AddFriendState>(
    'reports that no user was found',
    setUp: () =>
        when(() => friends.search(any())).thenAnswer((_) async => null),
    build: build,
    act: (cubit) => cubit.search('nobody'),
    expect: () => const [AddFriendSearching(), AddFriendNotFound()],
  );

  for (final (error, kind) in <(Exception, AppErrorKind)>[
    (const NetworkException(), AppErrorKind.network),
    (const ServerException(), AppErrorKind.unexpected),
  ]) {
    blocTest<AddFriendCubit, AddFriendState>(
      'fails as ${kind.name} on $error',
      setUp: () => when(() => friends.search(any())).thenThrow(error),
      build: build,
      act: (cubit) => cubit.search('dana_k'),
      expect: () => [const AddFriendSearching(), AddFriendFailed(kind)],
    );
  }

  test('ignores the answer to a search that was edited away', () async {
    final answer = Completer<FoundUser?>();
    when(() => friends.search(any())).thenAnswer((_) => answer.future);
    final cubit = build();
    final search = cubit.search('dana_k');

    cubit.queryChanged('dana_');
    answer.complete(dana);
    await search;

    expect(cubit.state, const AddFriendTyping());
    await cubit.close();
  });

  test('keeps only the latest of two searches', () async {
    final first = Completer<FoundUser?>();
    when(() => friends.search('first')).thenAnswer((_) => first.future);
    when(() => friends.search('second')).thenAnswer((_) async => null);
    final cubit = build();
    final earlier = cubit.search('first');

    await cubit.search('second');
    first.complete(dana);
    await earlier;

    expect(cubit.state, const AddFriendNotFound());
    await cubit.close();
  });

  test('drops an answer that arrives after closing', () async {
    final answer = Completer<FoundUser?>();
    when(() => friends.search(any())).thenAnswer((_) => answer.future);
    final cubit = build();
    final search = cubit.search('dana_k');

    await cubit.close();
    answer.complete(dana);

    await expectLater(search, completes);
  });

  group('after a friend action', () {
    FoundUser related(FriendRelation relation) => FoundUser(
      id: dana.id,
      username: dana.username,
      displayName: dana.displayName,
      relation: relation,
    );

    blocTest<AddFriendCubit, AddFriendState>(
      'shows the new relation of the user found',
      build: build,
      seed: () => const AddFriendFound(dana),
      act: (cubit) => cubit
        ..relationChanged('other', FriendRelation.friends)
        ..relationChanged(dana.id, FriendRelation.friends),
      expect: () => [AddFriendFound(related(FriendRelation.friends))],
    );

    blocTest<AddFriendCubit, AddFriendState>(
      'marks a failed send on the shown user only',
      setUp: () =>
          when(() => friends.search('dana_k'))
              .thenAnswer((_) async => related(FriendRelation.none)),
      build: () => AddFriendCubit(friends),
      act: (cubit) async {
        await cubit.search('dana_k');
        cubit
          ..sendFailed('other')
          ..sendFailed(dana.id);
      },
      skip: 2,
      expect: () => [
        AddFriendFound(related(FriendRelation.none), sendFailed: true),
      ],
    );

    blocTest<AddFriendCubit, AddFriendState>(
      'looks the user up again without a spinner',
      setUp: () =>
          when(() => friends.search('dana_k'))
              .thenAnswer((_) async => related(FriendRelation.incoming)),
      build: build,
      seed: () => const AddFriendFound(dana),
      act: (cubit) => cubit.reload(),
      expect: () => [AddFriendFound(related(FriendRelation.incoming))],
    );

    blocTest<AddFriendCubit, AddFriendState>(
      'keeps the result when looking it up again fails',
      setUp: () =>
          when(() => friends.search('dana_k'))
              .thenAnswer((_) async => throw const NetworkException()),
      build: build,
      seed: () => const AddFriendFound(dana),
      act: (cubit) => cubit.reload(),
      expect: () => const <AddFriendState>[],
    );
  });
}
