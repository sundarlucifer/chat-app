import 'dart:async';

import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// How many friend requests are waiting for an answer, from the cache.
class IncomingRequestsCubit extends Cubit<int> {
  new(FriendsRepository friends) : super(0) {
    _subscription = friends.watchLists().listen(
      (lists) => emit(lists?.incoming.length ?? 0),
    );
  }

  late final StreamSubscription<FriendLists?> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
