import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/friends/bloc/friend_actions_cubit.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_friends_repository.dart';

void main() {
  const dana = FriendUser(id: '1', username: 'dana_k', displayName: 'Dana Kim');
  const sam = FriendUser(id: '2', username: 'sam_o', displayName: 'Sam Ortiz');

  late MockFriendsRepository friends;

  setUp(() => friends = MockFriendsRepository());

  void answer(FriendRelation? relation) =>
      when(() => friends.perform(FriendAction.accept, dana))
          .thenAnswer((_) async => relation);

  const running = FriendActionsState(inProgress: {'1': FriendAction.accept});

  blocTest<FriendActionsCubit, FriendActionsState>(
    'reports the new relation',
    setUp: () => answer(FriendRelation.friends),
    build: () => FriendActionsCubit(friends),
    act: (cubit) => cubit.perform(FriendAction.accept, dana),
    expect: () => [
      running,
      const FriendActionsState(
        outcome: FriendActionDone(dana, FriendRelation.friends),
      ),
    ],
  );

  blocTest<FriendActionsCubit, FriendActionsState>(
    'fetches the lists after a gone request',
    setUp: () {
      answer(null);
      when(friends.refresh).thenAnswer((_) async {});
    },
    build: () => FriendActionsCubit(friends),
    act: (cubit) => cubit.perform(FriendAction.accept, dana),
    expect: () => [
      running,
      const FriendActionsState(
        outcome: FriendRequestGone(dana, upToDate: true),
      ),
    ],
    verify: (_) => verify(friends.refresh).called(1),
  );

  blocTest<FriendActionsCubit, FriendActionsState>(
    'reports a gone request whose fetch failed',
    setUp: () {
      answer(null);
      when(friends.refresh)
          .thenAnswer((_) async => throw const NetworkException());
    },
    build: () => FriendActionsCubit(friends),
    act: (cubit) => cubit.perform(FriendAction.accept, dana),
    expect: () => [
      running,
      const FriendActionsState(
        outcome: FriendRequestGone(dana, upToDate: false),
      ),
    ],
  );

  blocTest<FriendActionsCubit, FriendActionsState>(
    'reports a failure',
    setUp: () =>
        when(() => friends.perform(FriendAction.accept, dana))
            .thenAnswer((_) async => throw const NetworkException()),
    build: () => FriendActionsCubit(friends),
    act: (cubit) => cubit.perform(FriendAction.accept, dana),
    expect: () => [
      running,
      const FriendActionsState(
        outcome: FriendActionFailed(
          FriendAction.accept,
          dana,
          AppErrorKind.network,
        ),
      ),
    ],
  );

  test('runs one action per user at a time, others alongside', () async {
    final gate = Completer<FriendRelation?>();
    when(() => friends.perform(FriendAction.accept, dana))
        .thenAnswer((_) => gate.future);
    when(() => friends.perform(FriendAction.cancel, sam))
        .thenAnswer((_) => gate.future);
    final cubit = FriendActionsCubit(friends);
    addTearDown(cubit.close);

    unawaited(cubit.perform(FriendAction.accept, dana));
    unawaited(cubit.perform(FriendAction.accept, dana));
    unawaited(cubit.perform(FriendAction.decline, dana));
    unawaited(cubit.perform(FriendAction.cancel, sam));

    expect(cubit.state.inProgress, {
      '1': FriendAction.accept,
      '2': FriendAction.cancel,
    });
    verify(() => friends.perform(FriendAction.accept, dana)).called(1);
    verifyNever(() => friends.perform(FriendAction.decline, dana));

    gate.complete(FriendRelation.none);
    await pumpEventQueue();
    expect(cubit.state.inProgress, isEmpty);
  });

  test('does nothing once closed', () async {
    final cubit = FriendActionsCubit(friends);
    await cubit.close();

    await cubit.perform(FriendAction.accept, dana);

    verifyNever(() => friends.perform(FriendAction.accept, dana));
  });
}
