import 'package:chat_app/chat/bloc/unread_chats_cubit.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/widgets/tab_badge.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The Chats tab icon, badged with the number of chats with unread messages
/// (Q84).
class ChatsTabIcon extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => UnreadChatsCubit(context.read<MessagesRepository>()),
    child: BlocBuilder<UnreadChatsCubit, int>(
      builder: (context, count) => Semantics(
        // A bare number would not say what is counted.
        label: count > 0
            ? '$count chat${count == 1 ? '' : 's'} with unread messages'
            : null,
        excludeSemantics: true,
        child: TabBadge(
          count: count,
          maxCount: 99,
          child: const Icon(Icons.chat_bubble_outline),
        ),
      ),
    ),
  );
}
