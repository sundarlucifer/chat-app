import 'dart:async';

import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:chat_app/core/widgets/empty_view.dart';
import 'package:chat_app/core/widgets/error_view.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:chat_app/friends/bloc/friends_cubit.dart';
import 'package:chat_app/friends/bloc/friends_state.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The Friends tab: incoming requests, outgoing requests and friends.
class FriendsTab extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => FriendsCubit(context.read<FriendsRepository>()),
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
    );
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
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.screen),
      children: [
        if (lists.incoming.isNotEmpty) ...[
          const _Header('Incoming requests'),
          for (final user in lists.incoming) _Row(user),
        ],
        if (lists.outgoing.isNotEmpty) ...[
          const _Header('Outgoing requests'),
          for (final user in lists.outgoing)
            _Row(
              user,
              trailing: Text(
                'Pending',
                style: theme.textTheme.bodySmall!.copyWith(color: muted),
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
  const new(this.user, {this.trailing});

  final FriendUser user;
  final Widget? trailing;

  static const _avatarGap = 14.0;
  static const _usernameSize = 13.0;
  static const _usernameLineHeight = 18.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: 10,
        ),
        child: Row(
          children: [
            // The name is read from the text beside it.
            ExcludeSemantics(child: InitialsAvatar(name: user.displayName)),
            const SizedBox(width: _avatarGap),
            Expanded(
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
            ),
            if (trailing != null) ...[
              const SizedBox(width: _avatarGap),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
