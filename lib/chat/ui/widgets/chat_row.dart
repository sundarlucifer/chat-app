import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// One chat in the list: the partner, their newest message, its time and how
/// many of their messages are unread.
class ChatRow extends StatelessWidget {
  const new({required this.chat, required this.onTap, super.key});

  /// The preview's font size, by which the device's text scale is judged.
  static const double _bodySize = 14;

  /// The text scale above which the time goes under the preview.
  static const _largeTextScale = 1.3;

  final ChatSummary chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final name = chat.peerName ?? 'Unknown user';
    final last = chat.lastMessage;
    final largeText =
        MediaQuery.textScalerOf(context).scale(_bodySize) >
        _bodySize * _largeTextScale;
    final unread = chat.unreadCount;
    final time = Text(
      chatTime(context, last.createdAt),
      style: theme.textTheme.bodySmall!.copyWith(
        color: unread > 0 ? theme.colorScheme.secondary : muted,
        fontWeight: unread > 0 ? FontWeight.w600 : null,
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge!.copyWith(height: 20 / 16),
        ),
        const SizedBox(height: 1),
        Row(
          children: [
            if (last.status == MessageStatus.pending) ...[
              Icon(
                Icons.schedule,
                size: 13,
                color: muted,
                semanticLabel: 'Sending',
              ),
              const SizedBox(width: 7),
            ],
            if (last.status == MessageStatus.failed) ...[
              Text(
                '!',
                semanticsLabel: 'Not sent',
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                // One line, however many the message has.
                last.body.replaceAll(RegExp(r'\s*\n\s*'), ' '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: unread > 0 ? theme.colorScheme.onSurface : muted,
                  fontWeight: unread > 0 ? FontWeight.w500 : null,
                ),
              ),
            ),
          ],
        ),
        // Beside large text they would leave the name too little room.
        if (largeText)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              time,
              if (unread > 0) _UnreadBadge(count: unread),
            ],
          ),
      ],
    );
    return InkWell(
      onTap: onTap,
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: 14,
          ),
          child: Row(
            children: [
              ExcludeSemantics(child: InitialsAvatar(name: name)),
              const SizedBox(width: 14),
              Expanded(
                child: largeText
                    ? text
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(child: text),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              time,
                              // Takes its width but no height, so that the
                              // text doesn't move as a chat is read.
                              if (unread > 0)
                                Align(
                                  alignment: Alignment.topRight,
                                  heightFactor: 0,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: _UnreadBadge(count: unread),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The number of unread messages, shown as "99+" above 99.
class _UnreadBadge extends StatelessWidget {
  const new({required this.count});

  static const _cap = 99;

  final int count;

  @override
  Widget build(BuildContext context) {
    final shown = count > _cap ? '$_cap+' : '$count';
    return Badge(
      label: Text(
        shown,
        semanticsLabel: '$shown unread message${count == 1 ? '' : 's'}',
      ),
    );
  }
}
