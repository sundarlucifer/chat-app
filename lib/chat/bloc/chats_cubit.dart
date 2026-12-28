import 'dart:async';

import 'package:chat_app/chat/bloc/chats_state.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The chat list: shows the cache and catches it up when created.
class ChatsCubit extends Cubit<ChatsState> {
  new({
    required MessagesRepository messages,
    required FriendsRepository friends,
  }) : _messages = messages,
       super(const ChatsInitial()) {
    _subscription = messages.watchChats().listen(_onCache);
    _lists = friends.watchLists().listen(_onLists);
    unawaited(_refresh());
  }

  final MessagesRepository _messages;
  late final StreamSubscription<List<ChatSummary>?> _subscription;
  late final StreamSubscription<FriendLists?> _lists;

  List<ChatSummary>? _chats;

  /// Names from the friend list, which win over those kept with the chats, as
  /// in the chat header.
  Map<String, String> _friendNames = const {};

  /// A fetch that failed before the cache was read.
  AppErrorKind? _earlyFailure;

  void _onCache(List<ChatSummary>? chats) {
    _chats = chats;
    if (chats != null) {
      _emitChats(chats);
    } else if (state is ChatsInitial) {
      final failure = _earlyFailure;
      emit(failure == null ? const ChatsLoading() : ChatsLoadFailed(failure));
    }
  }

  void _onLists(FriendLists? lists) {
    if (lists == null) return;
    _friendNames = {
      for (final friend in lists.friends) friend.id: friend.displayName,
    };
    final chats = _chats;
    if (chats != null) _emitChats(chats);
  }

  void _emitChats(List<ChatSummary> chats) => emit(
    ChatsLoaded([
      for (final chat in chats)
        ChatSummary(
          peerId: chat.peerId,
          peerName: _friendNames[chat.peerId] ?? chat.peerName,
          lastMessage: chat.lastMessage,
          unreadCount: chat.unreadCount,
        ),
    ]),
  );

  /// Fetches again after a first load that failed.
  void retry() {
    if (state is! ChatsLoadFailed) return;
    emit(const ChatsLoading());
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    try {
      await _messages.refresh();
    } on Exception catch (error) {
      if (isClosed) return;
      // With chats cached, a failed fetch changes nothing. Until the cache
      // has been read, it is not known whether there are any.
      if (state is ChatsInitial) {
        _earlyFailure = AppErrorKind.of(error);
      } else if (state is ChatsLoading) {
        emit(ChatsLoadFailed(AppErrorKind.of(error)));
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await _lists.cancel();
    await super.close();
  }
}
