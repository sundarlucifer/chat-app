import 'package:chat_app/chat/bloc/chat_cubit.dart';
import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/widgets/message_list.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/connection_banner.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The chat with one friend.
class ChatScreen extends StatelessWidget {
  const new({required this.peerId, super.key});

  final String peerId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ChatCubit(
      messages: context.read<MessagesRepository>(),
      friends: context.read<FriendsRepository>(),
      peerId: peerId,
    ),
    child: BlocBuilder<ChatCubit, ChatState>(
      builder: (context, state) {
        final name = state.peerName;
        final messages = state.messages;
        return Scaffold(
          appBar: _ChatAppBar(name: name),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                const ConnectionBanner(),
                Expanded(
                  child: switch (messages) {
                    null => const Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(height: 80, child: LoadingView()),
                    ),
                    [] => _EmptyChat(name: name),
                    _ => MessageList(
                      messages: messages,
                      peerId: peerId,
                      peerName: name,
                    ),
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// The friend's avatar and display name, once known.
class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const new({required this.name});

  final String? name;

  static const double _nameSize = 17;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.toolbar);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = this.name;
    return AppBar(
      titleSpacing: 0,
      shape: Border(
        bottom: BorderSide(color: theme.colorScheme.surfaceContainer),
      ),
      title: name == null
          ? null
          : Row(
              children: [
                // The name is read from the text beside it.
                ExcludeSemantics(
                  child: InitialsAvatar(name: name, size: AvatarSize.small),
                ),
                const SizedBox(width: AppSpacing.fieldGap),
                Expanded(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge!.copyWith(
                      fontSize: _nameSize,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Sits low, where the first message will appear.
class _EmptyChat extends StatelessWidget {
  const new({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = this.name;
    final firstName = name?.trim().split(RegExp(r'\s+')).first;
    return Align(
      alignment: Alignment.bottomCenter,
      child: SingleChildScrollView(
        reverse: true,
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          children: [
            if (name != null) ...[
              ExcludeSemantics(child: InitialsAvatar(name: name)),
              const SizedBox(height: 20),
            ],
            Text('Say hi', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              firstName == null
                  ? 'This is the start of your chat.'
                  : 'This is the start of your chat with $firstName.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
