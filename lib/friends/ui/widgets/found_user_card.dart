import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:material_ui/material_ui.dart';

/// A search result, with what can be done about it.
class FoundUserCard extends StatelessWidget {
  const new({
    required this.user,
    required this.onAction,
    this.inProgress,
    this.sendFailed = false,
    super.key,
  });

  static const double _buttonHeight = 48;

  final FoundUser user;

  final ValueChanged<FriendAction> onAction;

  /// The action running on [user], if any.
  final FriendAction? inProgress;

  /// The last send failed with an unexpected error.
  final bool sendFailed;

  /// Null, so disabled, while another action is running.
  VoidCallback? _onPressed(FriendAction action) =>
      inProgress == null || inProgress == action
      ? () => onAction(action)
      : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final note = switch (user.relation) {
      FriendRelation.none => null,
      FriendRelation.self => "That's you",
      FriendRelation.friends => 'Already friends',
      FriendRelation.outgoing => 'Pending',
      FriendRelation.incoming => 'Sent you a friend request',
    };
    final actions = switch (user.relation) {
      FriendRelation.none => AppButton.primary(
        label: sendFailed ? 'Try again' : 'Send request',
        onPressed: _onPressed(FriendAction.send),
        inProgress: inProgress == FriendAction.send,
        height: _buttonHeight,
      ),
      FriendRelation.outgoing => _ButtonRow([
        AppButton.secondary(
          label: 'Cancel request',
          onPressed: _onPressed(FriendAction.cancel),
          inProgress: inProgress == FriendAction.cancel,
          small: true,
        ),
      ]),
      FriendRelation.incoming => _ButtonRow([
        AppButton.primary(
          label: 'Accept',
          onPressed: _onPressed(FriendAction.accept),
          inProgress: inProgress == FriendAction.accept,
          small: true,
        ),
        AppButton.secondary(
          label: 'Decline',
          onPressed: _onPressed(FriendAction.decline),
          inProgress: inProgress == FriendAction.decline,
          small: true,
        ),
      ]),
      FriendRelation.self || FriendRelation.friends => null,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: AppRadii.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: InitialsAvatar(
                name: user.displayName,
                size: AvatarSize.large,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.displayName,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            Text(
              '@${user.username}',
              textAlign: TextAlign.center,
              style: muted,
            ),
            if (note != null) ...[
              const SizedBox(height: 16),
              Text(
                note,
                textAlign: TextAlign.center,
                style: muted.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
            if (actions != null) ...[
              // A small button's tap target adds 6 above and below it.
              SizedBox(height: user.relation == FriendRelation.none ? 20 : 14),
              actions,
            ],
            if (sendFailed && user.relation == FriendRelation.none) ...[
              const SizedBox(height: 8),
              Text(
                'Something went wrong.',
                textAlign: TextAlign.center,
                style: muted.copyWith(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Small buttons, centered, wrapping when the text is large.
class _ButtonRow extends StatelessWidget {
  const new(this.buttons);

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) =>
      Wrap(alignment: WrapAlignment.center, spacing: 8, children: buttons);
}
