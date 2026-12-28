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
    _name = messages.watchPeerName(peerId).listen(_onCachedName);
  }

  final MessagesRepository _repository;
  final String _peerId;
  late final StreamSubscription<List<ChatMessage>> _messages;
  late final StreamSubscription<FriendLists?> _lists;
  late final StreamSubscription<String?> _name;

  /// The partner's name from the friend list, which wins over the one kept
  /// with the chat, the only one there is for someone who is not a friend.
  String? _friendName;
  String? _cachedName;

  /// Queues [body], which shows as pending at once, offline too. False if it
  /// could not be queued, so that the draft can be kept.
  Future<bool> send(String body) async {
    try {
      await _repository.send(_peerId, body, peerName: state.peerName);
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

  void _onCachedName(String? name) {
    _cachedName = name;
    _emitName();
  }

  void _emitName() => emit(
    ChatState(peerName: _friendName ?? _cachedName, messages: state.messages),
  );

  void _onLists(FriendLists? lists, String peerId) {
    for (final friend in lists?.friends ?? const <FriendUser>[]) {
      if (friend.id != peerId) continue;
      _friendName = friend.displayName;
      _emitName();
    }
  }

  @override
  Future<void> close() async {
    await _messages.cancel();
    await _lists.cancel();
    await _name.cancel();
    await super.close();
  }
}
