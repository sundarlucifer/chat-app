import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:equatable/equatable.dart';

/// The fetch of the page before the oldest message shown.
enum OlderMessages { idle, loading, failed }

/// One open chat, as cached on this device.
class ChatState extends Equatable {
  const new({
    this.peerName,
    this.messages,
    this.history,
    this.older = OlderMessages.idle,
  });

  /// The friend's display name; null until the cached lists name them.
  final String? peerName;

  /// Oldest first, unsent last; null until the cache has been read.
  final List<ChatMessage>? messages;

  /// Null until the cache has been read.
  final ChatHistory? history;

  final OlderMessages older;

  /// Whether there is nothing to show yet: an empty chat is only known to be
  /// one once it has been fetched.
  bool get isLoading =>
      messages == null || (messages!.isEmpty && !(history?.fetched ?? false));

  /// Nothing here goes back to null, so null keeps the value.
  ChatState copyWith({
    String? peerName,
    List<ChatMessage>? messages,
    ChatHistory? history,
    OlderMessages? older,
  }) => ChatState(
    peerName: peerName ?? this.peerName,
    messages: messages ?? this.messages,
    history: history ?? this.history,
    older: older ?? this.older,
  );

  @override
  List<Object?> get props => [peerName, messages, history, older];
}
