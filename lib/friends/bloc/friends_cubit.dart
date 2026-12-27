import 'dart:async';

import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The friend lists: shows the cache and fetches them again when created.
class FriendsCubit extends Cubit<FriendsState> {
  new(this._friends) : super(const FriendsInitial()) {
    _subscription = _friends.watchLists().listen(_onCache);
    unawaited(_refresh());
  }

  final FriendsRepository _friends;
  late final StreamSubscription<FriendLists?> _subscription;

  /// A fetch that failed before the cache was read.
  AppErrorKind? _earlyFailure;

  void _onCache(FriendLists? lists) {
    if (lists != null) {
      emit(FriendsLoaded(lists));
    } else if (state is FriendsInitial) {
      final failure = _earlyFailure;
      emit(
        failure == null ? const FriendsLoading() : FriendsLoadFailed(failure),
      );
    }
  }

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
      if (isClosed) return;
      // With lists cached, a failed fetch changes nothing. Until the cache
      // has been read, it is not known whether there are any.
      if (state is FriendsInitial) {
        _earlyFailure = AppErrorKind.of(error);
      } else if (state is FriendsLoading) {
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
