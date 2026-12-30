import 'dart:async';

import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The chat with one friend. Opening it only reads the cache: the server has no
/// conversation until a first message is sent.
class ChatCubit extends Cubit<ChatState> {
  new({
    required MessagesRepository messages,
    required FriendsRepository friends,
    required this._notifications,
    required String peerId,
    String? peerName,
  }) : _repository = messages,
       _friends = friends,
       _peerId = peerId,
       _openedByNotification = peerName != null,
       super(ChatState(peerName: peerName)) {
    _messages = messages.watchMessages(peerId).listen(_onMessages);
    _lists = friends.watchLists().listen((lists) => _onLists(lists, peerId));
    _peer = messages.watchPeer(peerId).listen(_onCachedPeer);
    _history = messages.watchHistory(peerId).listen(_onHistory);
    _peerRead = messages.watchPeerReadSeq(peerId).listen(_onPeerRead);
  }

  final MessagesRepository _repository;
  final FriendsRepository _friends;
  final NotificationRepository _notifications;
  final String _peerId;
  late final StreamSubscription<List<ChatMessage>> _messages;
  late final StreamSubscription<FriendLists?> _lists;
  late final StreamSubscription<({String? name, String? username})> _peer;
  late final StreamSubscription<ChatHistory> _history;
  late final StreamSubscription<int> _peerRead;

  /// The partner's name and username from the friend list, which win over the
  /// ones kept with the chat, the only ones there are for someone who is not a
  /// friend.
  String? _friendName;
  String? _friendUsername;
  String? _cachedName;
  String? _cachedUsername;

  /// The newest message's sequence number while the list is at the bottom.
  int? _bottomSeq;

  /// Only a notification's route names the partner. They were a friend when it
  /// was sent, so the lists cached on opening may just be behind.
  final bool _openedByNotification;
  bool _listsSeen = false;
  bool _inView = false;
  bool _onScreen = false;

  /// [seq] is the highest one on screen while the list is at the bottom, and
  /// null while it is scrolled up.
  void atBottom(int? seq) {
    if (seq == _bottomSeq) return;
    _bottomSeq = seq;
    _markRead();
  }

  /// Whether the chat is on screen and the app in the foreground, online or
  /// not. Coming to be so cancels its notification (Q28).
  void setOnScreen({required bool value}) {
    if (value == _onScreen) return;
    _onScreen = value;
    if (!value) return;
    final chatId = _repository.conversationIdWith(_peerId);
    if (chatId != null) unawaited(_notifications.cancelChat(chatId));
  }

  /// Whether the chat is on screen, the app in the foreground and online.
  void setInView({required bool value}) {
    if (value == _inView) return;
    _inView = value;
    _markRead();
  }

  /// Marks as read what is on screen (Q24). The repository sends only what
  /// raises the pointer and drops a failure, so the next change tries again.
  void _markRead() {
    final seq = _bottomSeq;
    if (_inView && seq != null) {
      unawaited(_repository.markRead(_peerId, seq));
    }
  }

  /// Queues [body], which shows as pending at once, offline too. False if it
  /// could not be queued, so that the draft can be kept.
  Future<bool> send(String body) async {
    try {
      await _repository.send(
        _peerId,
        body,
        peerName: state.peerName,
        peerUsername: state.peerUsername,
      );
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

  /// Fetches the page before the oldest message shown, if there is one and no
  /// fetch is running or has failed.
  Future<void> loadOlder() async {
    if (state.older != OlderMessages.idle) return;
    if (!(state.history?.hasOlder ?? false)) return;
    await _fetchOlder();
  }

  Future<void> retryOlder() async {
    if (state.older != OlderMessages.failed) return;
    await _fetchOlder();
  }

  Future<void> _fetchOlder() async {
    emit(state.copyWith(older: OlderMessages.loading));
    var result = OlderMessages.idle;
    try {
      await _repository.loadOlder(_peerId);
    } on Object catch (error, stackTrace) {
      // Offline, refused by the server, or a failed database write.
      if (isClosed) return;
      addError(error, stackTrace);
      result = OlderMessages.failed;
    }
    if (!isClosed) emit(state.copyWith(older: result));
  }

  void _onMessages(List<ChatMessage> messages) =>
      emit(state.copyWith(messages: messages));

  void _onHistory(ChatHistory history) =>
      emit(state.copyWith(history: history));

  void _onPeerRead(int seq) => emit(state.copyWith(peerReadSeq: seq));

  void _onCachedPeer(({String? name, String? username}) peer) {
    _cachedName = peer.name;
    _cachedUsername = peer.username;
    emit(
      state.copyWith(
        peerName: _friendName ?? _cachedName,
        peerUsername: _friendUsername ?? _cachedUsername,
      ),
    );
  }

  void _onLists(FriendLists? lists, String peerId) {
    final first = !_listsSeen;
    _listsSeen = true;
    // Nothing cached says nothing about the friendship.
    if (lists == null) return;
    final friend = lists.friends
        .where((friend) => friend.id == peerId)
        .firstOrNull;
    if (friend == null && first && _openedByNotification) {
      // The lists this caches say for certain.
      unawaited(_refreshFriends());
      return;
    }
    _friendName = friend?.displayName ?? _friendName;
    _friendUsername = friend?.username ?? _friendUsername;
    emit(
      state.copyWith(
        peerName: _friendName ?? _cachedName,
        peerUsername: _friendUsername ?? _cachedUsername,
        friend: friend,
        isFriend: friend != null,
      ),
    );
  }

  Future<void> _refreshFriends() async {
    try {
      await _friends.refresh();
    } on Object catch (error, stackTrace) {
      // Offline, or refused by the server; the catch-up tries again.
      if (!isClosed) addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() async {
    await _messages.cancel();
    await _lists.cancel();
    await _peer.cancel();
    await _history.cancel();
    await _peerRead.cancel();
    await super.close();
  }
}
