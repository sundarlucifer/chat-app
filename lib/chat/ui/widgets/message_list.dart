import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/chat/ui/widgets/message_bubble.dart';
import 'package:material_ui/material_ui.dart';

/// The messages of a chat, newest at the bottom, with a separator per day.
class MessageList extends StatelessWidget {
  const new({
    required this.messages,
    required this.peerId,
    required this.peerName,
    super.key,
  });

  /// Oldest first.
  final List<ChatMessage> messages;
  final String peerId;
  final String? peerName;

  static const double _side = 16;
  static const double _sameSenderGap = 4;
  static const double _senderGap = 12;
  static const double _aboveDay = 16;
  static const double _belowDay = 14;

  static bool _sameDay(DateTime a, DateTime b) => DateUtils.isSameDay(a, b);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Reversed, so that it starts at the newest and a short chat sits low.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(_side, 0, _side, _side),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final at = messages.length - 1 - index;
        final message = messages[at];
        final previous = at == 0 ? null : messages[at - 1];
        final newDay =
            previous == null ||
            !_sameDay(previous.createdAt, message.createdAt);
        final mine = message.senderId != peerId;
        final gap = newDay
            ? _belowDay
            : previous.senderId == message.senderId
            ? _sameSenderGap
            : _senderGap;
        return Column(
          key: ValueKey(message.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (newDay)
              Padding(
                padding: const EdgeInsets.only(top: _aboveDay),
                child: Text(
                  dayLabel(context, message.createdAt),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall!.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            SizedBox(height: gap),
            MessageBubble(
              message: message,
              mine: mine,
              sender: mine ? 'You' : peerName ?? 'Friend',
            ),
          ],
        );
      },
    );
  }
}
