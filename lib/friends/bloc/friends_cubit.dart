import 'dart:async';

import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The friend lists: shows the cache and fetches them again when created.
class FriendsCubit extends Cubit<FriendsState> {
  new(this._friends) : super(const FriendsLoading()) {
    _subscription = _friends.watchLists().listen((lists) {
      if (lists != null) emit(FriendsLoaded(lists));
    });
    unawaited(_refresh());
  }

  final FriendsRepository _friends;
  late final StreamSubscription<FriendLists?> _subscription;

  /// Fetches again after a first load that failed.
  void retry() {
    if (state is! FriendsLoadFailed) return;
    emit(const FriendsLoading());
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    try {
      await _friends.refresh();
    } on Exception catch (error) {
      // With lists cached, a failed fetch changes nothing.
      if (!isClosed && state is! FriendsLoaded) {
        emit(FriendsLoadFailed(AppErrorKind.of(error)));
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
