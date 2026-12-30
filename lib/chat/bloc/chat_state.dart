import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:equatable/equatable.dart';

/// The fetch of the page before the oldest message shown.
enum OlderMessages { idle, loading, failed }

/// One open chat, as cached on this device.
class ChatState extends Equatable {
  const new({
    this.peerName,
    this.peerUsername,
    this.friend,
    this.isFriend,
    this.messages,
    this.history,
    this.older = OlderMessages.idle,
    this.peerReadSeq = 0,
  });

  /// The friend's display name; null until the cached lists name them.
  final String? peerName;

  /// The partner's username; null until the cache has one.
  final String? peerUsername;

  /// The partner's entry in the friend list, as last listed.
  final FriendUser? friend;

  /// Whether the cached lists have them as a friend; null until they are known.
  final bool? isFriend;

  /// Oldest first, unsent last; null until the cache has been read.
  final List<ChatMessage>? messages;

  /// Null until the cache has been read.
  final ChatHistory? history;

  final OlderMessages older;

  /// How far the partner has read; 0 if nothing.
  final int peerReadSeq;

  /// Whether there is nothing to show yet: an empty chat is only known to be
  /// one once it has been fetched.
  bool get isLoading =>
      messages == null || (messages!.isEmpty && !(history?.fetched ?? false));

  /// Only a cached friendship that is gone stops messaging.
  bool get isReadOnly => isFriend == false;

  /// Nothing here goes back to null, so null keeps the value.
  ChatState copyWith({
    String? peerName,
    String? peerUsername,
    FriendUser? friend,
    bool? isFriend,
    List<ChatMessage>? messages,
    ChatHistory? history,
    OlderMessages? older,
    int? peerReadSeq,
  }) => ChatState(
    peerName: peerName ?? this.peerName,
    peerUsername: peerUsername ?? this.peerUsername,
    friend: friend ?? this.friend,
    isFriend: isFriend ?? this.isFriend,
    messages: messages ?? this.messages,
    history: history ?? this.history,
    older: older ?? this.older,
    peerReadSeq: peerReadSeq ?? this.peerReadSeq,
  );

  @override
  List<Object?> get props => [
    peerName,
    peerUsername,
    friend,
    isFriend,
    messages,
    history,
    older,
    peerReadSeq,
  ];
}
