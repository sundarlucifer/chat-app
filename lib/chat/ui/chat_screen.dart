import 'dart:async';

import 'package:chat_app/chat/bloc/chat_cubit.dart';
import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/widgets/composer.dart';
import 'package:chat_app/chat/ui/widgets/message_list.dart';
import 'package:chat_app/chat/ui/widgets/older_messages_header.dart';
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
      builder: (context, state) => Scaffold(
        appBar: _ChatAppBar(name: state.peerName),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              const ConnectionBanner(),
              Expanded(
                child: _Conversation(state: state, peerId: peerId),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The messages with the composer under them.
class _Conversation extends StatefulWidget {
  const new({required this.state, required this.peerId});

  final ChatState state;
  final String peerId;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<bool> _send(String body) {
    final queued = context.read<ChatCubit>().send(body);
    // The new message then appears in view.
    if (_scroll.hasClients) _scroll.jumpTo(0);
    return queued;
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.state.peerName;
    final messages = widget.state.messages;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          Expanded(
            child: switch (messages) {
              _ when widget.state.isLoading => const Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(height: 80, child: LoadingView()),
              ),
              [] => _EmptyChat(name: name),
              _ => MessageList(
                messages: messages!,
                peerId: widget.peerId,
                peerName: name,
                controller: _scroll,
                header: (widget.state.history?.hasOlder ?? false)
                    ? OlderMessagesHeader(
                        status: widget.state.older,
                        oldestId: messages.first.id,
                        onLoad: () =>
                            unawaited(context.read<ChatCubit>().loadOlder()),
                        onRetry: () =>
                            unawaited(context.read<ChatCubit>().retryOlder()),
                      )
                    : const SizedBox(height: OlderMessagesHeader.height),
                onDiscard: (id) =>
                    unawaited(context.read<ChatCubit>().discard(id)),
              ),
            },
          ),
          // Bounded, so that large text scrolls in the field rather than
          // overflowing above the keyboard.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight),
            child: Composer(onSend: _send),
          ),
        ],
      ),
    );
  }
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
