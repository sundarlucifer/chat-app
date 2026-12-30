import 'dart:async';

import 'package:chat_app/chat/bloc/chat_cubit.dart';
import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/widgets/composer.dart';
import 'package:chat_app/chat/ui/widgets/message_list.dart';
import 'package:chat_app/chat/ui/widgets/older_messages_header.dart';
import 'package:chat_app/core/router/enclosing_route.dart';
import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/connection_banner.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The chat with one friend.
class ChatScreen extends StatelessWidget {
  const new({
    required this.peerId,
    required this.onUnfriend,
    this.peerName,
    super.key,
  });

  final String peerId;

  /// Their name from a tapped notification, shown until the cache has one.
  final String? peerName;

  /// Asks before unfriending, from the app bar's menu. Comes from the router,
  /// as it belongs to the friends feature.
  final void Function(BuildContext context, FriendUser friend) onUnfriend;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ChatCubit(
      messages: context.read<MessagesRepository>(),
      friends: context.read<FriendsRepository>(),
      notifications: context.read<NotificationRepository>(),
      peerId: peerId,
      peerName: peerName,
    ),
    child: _InViewReporter(
      child: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) => Scaffold(
          appBar: _ChatAppBar(
            name: state.peerName,
            username: state.peerUsername,
            onUnfriend: switch ((state.isFriend, state.friend)) {
              (true, final friend?) => () => onUnfriend(context, friend),
              _ => null,
            },
          ),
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
    ),
  );
}

/// Tells the cubit whether what the chat shows counts as seen (Q24): it is the
/// route on top, the app is in the foreground and it is online.
class _InViewReporter extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_InViewReporter> createState() => _InViewReporterState();
}

class _InViewReporterState extends State<_InViewReporter> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _report());
  }

  /// Runs on opening, and as routes go over the chat and away.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _report() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final onScreen =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        EnclosingRoute.isCurrentOf(context) &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed);
    context.read<ChatCubit>()
      ..setOnScreen(value: onScreen)
      ..setInView(
        value: onScreen && context.read<SyncCubit>().state == SyncStatus.online,
      );
  }

  @override
  Widget build(BuildContext context) => BlocListener<SyncCubit, SyncStatus>(
    listener: (_, _) => _report(),
    child: widget.child,
  );
}

/// The messages with the composer under them, or the notice that stands in for
/// it once they are no longer a friend.
class _Conversation extends StatefulWidget {
  const new({required this.state, required this.peerId});

  final ChatState state;
  final String peerId;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _list = GlobalKey<MessageListState>();

  Future<bool> _send(String body) {
    final queued = context.read<ChatCubit>().send(body);
    // The new message then appears in view.
    _list.currentState?.jumpToBottom();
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
              // No invitation to write where nothing can be sent.
              [] when widget.state.isReadOnly => const SizedBox.shrink(),
              [] => _EmptyChat(name: name),
              _ => MessageList(
                key: _list,
                messages: messages!,
                peerReadSeq: widget.state.peerReadSeq,
                peerId: widget.peerId,
                peerName: name,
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
                onRead: context.read<ChatCubit>().atBottom,
              ),
            },
          ),
          // Bounded, so that large text scrolls in the field rather than
          // overflowing above the keyboard.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight),
            child: widget.state.isReadOnly
                ? const _ReadOnlyNotice()
                : Composer(onSend: _send),
          ),
        ],
      ),
    );
  }
}

/// Where the composer was, without saying why it is gone.
class _ReadOnlyNotice extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.surfaceContainer),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: 20,
          ),
          child: Text(
            "You can't message this person",
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// The friend's avatar, display name and @username, each once known.
class _ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  const new({
    required this.name,
    required this.username,
    required this.onUnfriend,
  });

  final String? name;
  final String? username;

  /// Null hides the menu, which only friends get.
  final VoidCallback? onUnfriend;

  static const double _nameSize = 17;
  static const double _usernameSize = 13;
  static const double _usernameLineHeight = 18;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.toolbar);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = this.name;
    final username = this.username;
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge!.copyWith(
                          fontSize: _nameSize,
                        ),
                      ),
                      if (username != null)
                        Text(
                          '@$username',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium!.copyWith(
                            fontSize: _usernameSize,
                            height: _usernameLineHeight / _usernameSize,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
      actionsPadding: const EdgeInsets.only(right: 4),
      actions: [
        if (onUnfriend case final onUnfriend?)
          PopupMenuButton<VoidCallback>(
            tooltip: 'More options',
            position: PopupMenuPosition.under,
            constraints: const BoxConstraints(minWidth: 176),
            // 12 from the screen edge, just over the app bar's border.
            offset: const Offset(-8, -4),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: onUnfriend,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: const Row(
                  children: [
                    Icon(Icons.person_remove_outlined, size: 18),
                    SizedBox(width: AppSpacing.fieldGap),
                    Text('Unfriend'),
                  ],
                ),
              ),
            ],
          ),
      ],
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
