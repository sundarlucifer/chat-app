import 'dart:async';

import 'package:chat_app/chat/bloc/chats_cubit.dart';
import 'package:chat_app/chat/bloc/chats_state.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/widgets/chat_row.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:chat_app/core/widgets/empty_view.dart';
import 'package:chat_app/core/widgets/error_view.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The chats with a message, the newest first.
class ChatsTab extends StatelessWidget {
  const new({required this.onFindFriends, super.key});

  /// Opens the Friends tab, from the empty list.
  final VoidCallback onFindFriends;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChatsCubit(
        messages: context.read<MessagesRepository>(),
        friends: context.read<FriendsRepository>(),
      ),
      child: BlocBuilder<ChatsCubit, ChatsState>(
        builder: (context, state) => switch (state) {
          ChatsInitial() => const SizedBox.shrink(),
          ChatsLoading() => const LoadingView(),
          ChatsLoadFailed(:final kind) => ErrorView(
            kind: kind,
            onRetry: context.read<ChatsCubit>().retry,
          ),
          ChatsLoaded(:final chats) when chats.isEmpty => EmptyView(
            illustration: const AppLogo(size: 72),
            title: 'No chats yet',
            message: 'Pick someone in Friends and say hi.',
            actionLabel: 'Go to Friends',
            onAction: onFindFriends,
          ),
          ChatsLoaded(:final chats) => ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              return ChatRow(
                key: ValueKey(chat.peerId),
                chat: chat,
                onTap: () =>
                    unawaited(context.push(AppRoutes.chatFor(chat.peerId))),
              );
            },
          ),
        },
      ),
    );
  }
}
