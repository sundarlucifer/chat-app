import 'package:chat_app/chat/data/chat_message.dart';
import 'package:equatable/equatable.dart';

/// One open chat, as cached on this device.
class ChatState extends Equatable {
  const new({this.peerName, this.messages});

  /// The friend's display name; null until the cached lists name them.
  final String? peerName;

  /// Oldest first, unsent last; null until the cache has been read.
  final List<ChatMessage>? messages;

  @override
  List<Object?> get props => [peerName, messages];
}
