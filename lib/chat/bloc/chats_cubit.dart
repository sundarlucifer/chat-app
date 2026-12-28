import 'dart:async';

import 'package:chat_app/chat/bloc/chats_state.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The chat list: shows the cache and catches it up when created.
class ChatsCubit extends Cubit<ChatsState> {
  new(this._messages) : super(const ChatsInitial()) {
    _subscription = _messages.watchChats().listen(_onCache);
    unawaited(_refresh());
  }

  final MessagesRepository _messages;
  late final StreamSubscription<List<ChatSummary>?> _subscription;

  /// A fetch that failed before the cache was read.
  AppErrorKind? _earlyFailure;

  void _onCache(List<ChatSummary>? chats) {
    if (chats != null) {
      emit(ChatsLoaded(chats));
    } else if (state is ChatsInitial) {
      final failure = _earlyFailure;
      emit(failure == null ? const ChatsLoading() : ChatsLoadFailed(failure));
    }
  }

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
    await super.close();
  }
}
