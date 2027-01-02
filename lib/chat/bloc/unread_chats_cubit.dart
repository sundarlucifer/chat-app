import 'dart:async';

import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// How many chats have unread messages, from the cache (Q84).
class UnreadChatsCubit extends Cubit<int> {
  new(MessagesRepository messages) : super(0) {
    _subscription = messages.watchChats().listen(
      (chats) => emit(chats?.where((chat) => chat.unreadCount > 0).length ?? 0),
    );
  }

  late final StreamSubscription<List<ChatSummary>?> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
