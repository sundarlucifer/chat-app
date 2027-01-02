import 'package:equatable/equatable.dart';

/// What a push is about, by the `type` of its data.
enum PushType {
  message('message'),
  friendRequest('friend_request'),
  friendAccepted('friend_accepted');

  new(this.wireName);

  final String wireName;
}

/// One push, read from the data that the `push` Edge Function sends.
class IncomingPush extends Equatable {
  const new _({
    required this.type,
    required this.recipientId,
    required this.senderId,
    required this.senderName,
    this.conversationId,
    this.text,
  });

  /// Null for data that this version of the app can't show.
  static IncomingPush? tryParse(Map<String, dynamic> data) {
    String? read(String key) => switch (data[key]) {
      final String value => value,
      _ => null,
    };

    final type = PushType.values
        .where((type) => type.wireName == data['type'])
        .firstOrNull;
    final recipientId = read('recipient_id');
    final senderId = read('sender_id');
    if (type == null || recipientId == null || senderId == null) return null;
    final conversationId = read('conversation_id');
    final text = read('text');
    if (type == PushType.message && (conversationId == null || text == null)) {
      return null;
    }
    return IncomingPush._(
      type: type,
      recipientId: recipientId,
      senderId: senderId,
      senderName: read('sender_name') ?? '',
      conversationId: conversationId,
      text: text,
    );
  }

  final PushType type;

  /// The account the push is for.
  final String recipientId;

  /// Who sent the message or request, or accepted it.
  final String senderId;

  /// Empty when the server has no name for the sender.
  final String senderName;

  /// Set for a [PushType.message].
  final String? conversationId;

  /// Set for a [PushType.message], already truncated by the server.
  final String? text;

  /// The name to show for the sender.
  String get displayName => senderName.isEmpty ? 'Someone' : senderName;

  @override
  List<Object?> get props => [
    type,
    recipientId,
    senderId,
    senderName,
    conversationId,
    text,
  ];
}
