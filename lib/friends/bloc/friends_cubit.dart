import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The friend lists: shows the cache and fetches them again when created.
class FriendsCubit extends Cubit<FriendsState> {
  new(this._friends, ConnectivityRepository connectivity)
    : super(const FriendsInitial()) {
    _subscription = _friends.watchLists().listen(_onCache);
    _statuses = connectivity.changes.listen(_onStatus);
    _onStatus(connectivity.status);
    unawaited(_refresh());
  }

  /// How often to try the server again while offline. Only a successful request
  /// ends the offline state, and the disabled actions can't make one.
  static const retryInterval = Duration(seconds: 10);

  final FriendsRepository _friends;
  late final StreamSubscription<FriendLists?> _subscription;
  late final StreamSubscription<ConnectivityStatus> _statuses;
  Timer? _retryTimer;
  bool _refreshing = false;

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

  void _onStatus(ConnectivityStatus status) {
    if (status == ConnectivityStatus.offline) {
      _retryTimer ??= Timer.periodic(
        retryInterval,
        (_) => unawaited(_refresh()),
      );
    } else {
      _retryTimer?.cancel();
      _retryTimer = null;
    }
  }

  Future<void> _refresh() async {
    // A slow fetch can outlast the retry interval.
    if (_refreshing) return;
    _refreshing = true;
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
    } finally {
      _refreshing = false;
    }
  }

  @override
  Future<void> close() async {
    _retryTimer?.cancel();
    await _subscription.cancel();
    await _statuses.cancel();
    await super.close();
  }
}
