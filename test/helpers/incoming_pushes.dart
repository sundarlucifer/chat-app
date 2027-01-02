import 'package:chat_app/push/data/incoming_push.dart';

/// The data of a message push from Sam to the account `me`.
Map<String, String> pushData({
  String type = 'message',
  String recipientId = 'me',
  String senderId = 'sam',
  String senderName = 'Sam Rivera',
  String text = 'hi',
}) => {
  'type': type,
  'recipient_id': recipientId,
  'sender_id': senderId,
  'sender_name': senderName,
  if (type == 'message') ...{'conversation_id': 'c', 'text': text},
};

IncomingPush messagePush({String senderId = 'sam', String text = 'hi'}) =>
    IncomingPush.tryParse(pushData(senderId: senderId, text: text))!;
