import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// One chat in the list: the partner, their newest message and its time.
class ChatRow extends StatelessWidget {
  const new({required this.chat, required this.onTap, super.key});

  final ChatSummary chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final name = chat.peerName ?? 'Unknown user';
    final last = chat.lastMessage;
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge!.copyWith(
                              height: 20 / 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          chatTime(context, last.createdAt),
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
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
                              color: muted,
                            ),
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
