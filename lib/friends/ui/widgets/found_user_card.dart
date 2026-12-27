import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:material_ui/material_ui.dart';

/// A search result, with what can be done about it.
class FoundUserCard extends StatelessWidget {
  const new({required this.user, super.key});

  static const double _buttonHeight = 48;

  final FoundUser user;

  // The actions are wired in S-18. A callback, not null, keeps the enabled
  // look until then.
  static void _notWired() {}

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
      FriendRelation.none => const AppButton.primary(
        label: 'Send request',
        onPressed: _notWired,
        height: _buttonHeight,
      ),
      FriendRelation.outgoing => const _ButtonRow([
        AppButton.secondary(
          label: 'Cancel request',
          onPressed: _notWired,
          small: true,
        ),
      ]),
      FriendRelation.incoming => const _ButtonRow([
        AppButton.primary(label: 'Accept', onPressed: _notWired, small: true),
        AppButton.secondary(
          label: 'Decline',
          onPressed: _notWired,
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
            Center(child: InitialsAvatar(name: user.displayName, large: true)),
            const SizedBox(height: 12),
            Text(
              user.displayName,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 2),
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
                style: muted.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
            if (actions != null) ...[
              // A small button's tap target adds 6 above and below it.
              SizedBox(height: user.relation == FriendRelation.none ? 20 : 14),
              actions,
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
