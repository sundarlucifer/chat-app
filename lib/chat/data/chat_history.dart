import 'package:equatable/equatable.dart';

/// How much of one chat is cached on this device.
class ChatHistory extends Equatable {
  const new({required this.fetched, required this.hasOlder});

  /// Whether the chat has been downloaded. Until then, having no messages
  /// does not mean that there are none.
  final bool fetched;

  /// Whether the server has messages older than the ones shown.
  final bool hasOlder;

  @override
  List<Object?> get props => [fetched, hasOlder];
}
