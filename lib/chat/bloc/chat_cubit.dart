import 'dart:async';

import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The chat with one friend. Opening it only reads: the server has no
/// conversation until a first message is sent.
class ChatCubit extends Cubit<ChatState> {
  new({
    required MessagesRepository messages,
    required FriendsRepository friends,
    required String peerId,
  }) : _repository = messages,
       _peerId = peerId,
       super(const ChatState()) {
    _messages = messages.watchMessages(peerId).listen(_onMessages);
    _lists = friends.watchLists().listen((lists) => _onLists(lists, peerId));
  }

  final MessagesRepository _repository;
  final String _peerId;
  late final StreamSubscription<List<ChatMessage>> _messages;
  late final StreamSubscription<FriendLists?> _lists;

  /// Queues [body], which shows as pending at once, offline too. False if it
  /// could not be queued, so that the draft can be kept.
  Future<bool> send(String body) async {
    try {
      await _repository.send(_peerId, body);
      return true;
    } on Object catch (error, stackTrace) {
      // A failed database write, or signed out.
      addError(error, stackTrace);
      return false;
    }
  }

  /// Drops an unsent message, on this device only.
  Future<void> discard(String messageId) async {
    try {
      await _repository.discard(messageId);
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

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
