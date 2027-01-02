import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:material_ui/material_ui.dart';

/// The card of one in-app notification (`design/tokens.md`).
class InAppNotificationCard extends StatelessWidget {
  const new({
    required this.push,
    required this.serial,
    required this.onTap,
    required this.onDismiss,
    super.key,
  });

  final IncomingPush push;

  /// Tells this notification from the one before it.
  final int serial;

  /// The screen reader's actions; touches are handled around the card.
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  String get _text => switch (push.type) {
    PushType.message => push.text!.replaceAll(RegExp(r'[\r\n]+'), ' '),
    PushType.friendRequest => 'Sent you a friend request',
    PushType.friendAccepted => 'Accepted your friend request',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.bodyMedium!;
    final name = push.displayName;
    final text = _text;
    // The semantics are beside the visuals, not around them: the node is a
    // new one for each notification, so that a screen reader announces it,
    // while the visuals stay and cross-fade.
    return Stack(
      children: [
        ExcludeSemantics(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              borderRadius: AppRadii.system,
              boxShadow: AppShadows.toast,
            ),
            child: Material(
              color: colors.surfaceContainerHighest,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadii.system,
                side: BorderSide(color: colors.outline),
              ),
              child: Padding(
                // Inside the border.
                padding: const EdgeInsets.fromLTRB(13, 13, 17, 13),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Row(
                    key: ValueKey(serial),
                    children: [
                      InitialsAvatar(name: name, size: AvatarSize.small),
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
                              style: style.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: style.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Semantics(
            key: ValueKey(serial),
            container: true,
            liveRegion: true,
            button: true,
            label: '$name\n$text',
            onTap: onTap,
            onDismiss: onDismiss,
          ),
        ),
      ],
    );
  }
}
