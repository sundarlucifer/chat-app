import 'package:equatable/equatable.dart';

enum MessageStatus {
  /// Waiting to be sent, or sent without an answer yet.
  pending,

  /// Rejected by the server for good (Q31).
  failed,

  /// Stored by the server.
  sent,
}

/// A text message of a chat.
class ChatMessage extends Equatable {
  const new({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.status,
    required this.createdAt,
    this.seq,
    this.sentAt,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final MessageStatus status;

  /// When it was written by this device's clock while unsent, and [sentAt]
  /// after.
  final DateTime createdAt;

  /// The server's order in the chat (Q20); null until sent.
  final int? seq;

  /// When the server received it; null until sent.
  final DateTime? sentAt;

  @override
  List<Object?> get props => [
    id,
    conversationId,
    senderId,
    body,
    status,
    createdAt,
    seq,
    sentAt,
  ];
}
