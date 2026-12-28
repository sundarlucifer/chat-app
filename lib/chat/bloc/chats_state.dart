import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';

sealed class ChatsState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The cache has not been read yet.
final class ChatsInitial extends ChatsState {
  const new();
}

/// Nothing cached yet, and the first fetch is running.
final class ChatsLoading extends ChatsState {
  const new();
}

/// Nothing cached, and the fetch failed.
final class ChatsLoadFailed extends ChatsState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

final class ChatsLoaded extends ChatsState {
  const new(this.chats);

  /// The newest first.
  final List<ChatSummary> chats;

  @override
  List<Object?> get props => [chats];
}
