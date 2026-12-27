import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:chat_app/core/widgets/empty_view.dart';
import 'package:chat_app/core/widgets/error_view.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:chat_app/friends/bloc/friend_actions_cubit.dart';
import 'package:chat_app/friends/bloc/friends_cubit.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/widgets/friend_action_notice.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The Friends tab: incoming requests, outgoing requests and friends.
class FriendsTab extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => FriendsCubit(
            context.read<FriendsRepository>(),
            context.read<ConnectivityRepository>(),
          ),
        ),
        BlocProvider(
          create: (context) =>
              FriendActionsCubit(context.read<FriendsRepository>()),
        ),
      ],
      child: BlocListener<FriendActionsCubit, FriendActionsState>(
        listenWhen: (previous, current) => previous.outcome != current.outcome,
        listener: _onOutcome,
        child: BlocBuilder<FriendsCubit, FriendsState>(
          builder: (context, state) => switch (state) {
            FriendsInitial() => const SizedBox.shrink(),
            FriendsLoading() => const LoadingView(),
            FriendsLoadFailed(:final kind) => ErrorView(
              kind: kind,
              onRetry: context.read<FriendsCubit>().retry,
            ),
            FriendsLoaded(:final lists) when lists.isEmpty => EmptyView(
              illustration: const AppLogo(size: 72),
              title: 'No friends yet',
              message: 'Find people by their exact username.',
              actionLabel: 'Add friend',
              onAction: () => _addFriend(context),
            ),
            FriendsLoaded(:final lists) => _Lists(lists),
          },
        ),
      ),
    );
  }

  void _onOutcome(BuildContext context, FriendActionsState state) {
    switch (state.outcome) {
      // The lists show how it went.
      case null || FriendActionDone():
        break;
      case FriendRequestGone():
        showRequestGoneNotice(context, message: 'The list is up to date now.');
      case FriendActionFailed(:final action, :final user, :final kind):
        final actions = context.read<FriendActionsCubit>();
        showFailedActionNotice(
          context,
          kind,
          onRetry: () => unawaited(actions.perform(action, user)),
        );
    }
  }
}

void _addFriend(BuildContext context) =>
    unawaited(context.push(AppRoutes.addFriend));

class _Lists extends StatelessWidget {
  const new(this.lists);

  final FriendLists lists;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final inProgress = context.watch<FriendActionsCubit>().state.inProgress;
    final offline =
        context.watch<ConnectivityCubit>().state == ConnectivityStatus.offline;

    /// Null while [user]'s row can't take [action].
    VoidCallback? perform(FriendAction action, FriendUser user) {
      final running = inProgress[user.id];
      if (offline || (running != null && running != action)) return null;
      return () =>
          unawaited(context.read<FriendActionsCubit>().perform(action, user));
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.screen),
      children: [
        if (lists.incoming.isNotEmpty) ...[
          const _Header('Incoming requests'),
          for (final user in lists.incoming)
            _Row(
              user,
              key: ValueKey(user.id),
              // Wraps when the text is large.
              below: Wrap(
                spacing: 8,
                children: [
                  AppButton.primary(
                    label: 'Accept',
                    onPressed: perform(FriendAction.accept, user),
                    inProgress: inProgress[user.id] == FriendAction.accept,
                    small: true,
                  ),
                  AppButton.secondary(
                    label: 'Decline',
                    onPressed: perform(FriendAction.decline, user),
                    inProgress: inProgress[user.id] == FriendAction.decline,
                    small: true,
                  ),
                ],
              ),
            ),
        ],
        if (lists.outgoing.isNotEmpty) ...[
          const _Header('Outgoing requests'),
          for (final user in lists.outgoing)
            _Row(
              user,
              key: ValueKey(user.id),
              trailing: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Pending',
                    style: theme.textTheme.bodySmall!.copyWith(color: muted),
                  ),
                  if (inProgress[user.id] == FriendAction.cancel)
                    const _CancelSpinner()
                  else
                    TextLink(
                      label: 'Cancel',
                      onPressed: perform(FriendAction.cancel, user),
                      alignment: AlignmentDirectional.centerEnd,
                    ),
                ],
              ),
            ),
        ],
        const _Header('Friends'),
        for (final user in lists.friends) _Row(user),
        if (lists.friends.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              8,
              AppSpacing.screen,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No friends yet.',
                  style: theme.textTheme.bodyMedium!.copyWith(color: muted),
                ),
                TextLink(
                  label: 'Add friend',
                  onPressed: () => _addFriend(context),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      // With the padding of the rows around it, this gives the design's
      // spacing between sections.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        18,
        AppSpacing.screen,
        6,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.labelSmall!.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const new(this.user, {this.trailing, this.below, super.key});

  final FriendUser user;
  final Widget? trailing;

  /// Actions under the name.
  final Widget? below;

  static const _avatarGap = 14.0;
  static const _usernameSize = 13.0;
  static const _usernameLineHeight = 18.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Merged without the actions, which keep their own semantics.
    final name = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            user.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
          Text(
            '@${user.username}',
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
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screen,
        vertical: 10,
      ),
      child: Row(
        crossAxisAlignment: below == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          // The name is read from the text beside it.
          ExcludeSemantics(child: InitialsAvatar(name: user.displayName)),
          const SizedBox(width: _avatarGap),
          Expanded(
            child: below == null
                ? name
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      name,
                      // A small button's tap target adds 6 above it.
                      const SizedBox(height: 4),
                      below!,
                    ],
                  ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: _avatarGap),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Stands in for the "Cancel" link while it runs.
class _CancelSpinner extends StatelessWidget {
  const new();

  static const _size = 16.0;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox.square(
      dimension: 48,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: SizedBox.square(
          dimension: _size,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: color,
            backgroundColor: color.withValues(alpha: 0.25),
            semanticsLabel: 'Cancel',
          ),
        ),
      ),
    );
  }
}
