import 'package:chat_app/chat/data/chat_message.dart';
import 'package:equatable/equatable.dart';

/// One chat in the Chats list, with its newest message.
class ChatSummary extends Equatable {
  const new({
    required this.peerId,
    required this.peerName,
    required this.lastMessage,
    this.unreadCount = 0,
  });

  final String peerId;

  /// Null until the partner's profile has been fetched.
  final String? peerName;
  final ChatMessage lastMessage;

  /// How many of the partner's messages are unread (Q66).
  final int unreadCount;

  @override
  List<Object?> get props => [peerId, peerName, lastMessage, unreadCount];
}
