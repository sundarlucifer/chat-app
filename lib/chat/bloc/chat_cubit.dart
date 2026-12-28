import 'dart:async';

import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Follows the chat with one friend. It only reads: the server has no
/// conversation until a first message is sent.
class ChatCubit extends Cubit<ChatState> {
  new({
    required MessagesRepository messages,
    required FriendsRepository friends,
    required String peerId,
  }) : super(const ChatState()) {
    _messages = messages.watchMessages(peerId).listen(_onMessages);
    _lists = friends.watchLists().listen((lists) => _onLists(lists, peerId));
  }

  late final StreamSubscription<List<ChatMessage>> _messages;
  late final StreamSubscription<FriendLists?> _lists;

  void _onMessages(List<ChatMessage> messages) =>
      emit(ChatState(peerName: state.peerName, messages: messages));

  void _onLists(FriendLists? lists, String peerId) {
    for (final friend in lists?.friends ?? const <FriendUser>[]) {
      if (friend.id != peerId) continue;
      emit(ChatState(peerName: friend.displayName, messages: state.messages));
    }
  }

  @override
  Future<void> close() async {
    await _messages.cancel();
    await _lists.cancel();
    await super.close();
  }
}
