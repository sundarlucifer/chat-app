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
    required this.onDiscard,
    this.controller,
    this.header,
    super.key,
  });

  /// Oldest first.
  final List<ChatMessage> messages;
  final String peerId;
  final String? peerName;

  /// Called with the ID of an unsent message to drop.
  final ValueChanged<String> onDiscard;

  /// Its offset 0 is the newest message.
  final ScrollController? controller;

  /// Scrolls above the oldest message.
  final Widget? header;

  static const double _side = 16;
  static const double _bottom = 8;
  static const double _sameSenderGap = 4;
  static const double _senderGap = 12;
  static const double _aboveDay = 16;
  static const double _belowDay = 12;

  /// The indexes of [messages] that start a day. Unsent messages are last and
  /// keep the time they were written, so an earlier day can follow a later one
  /// and gets no separator.
  Set<int> _dayStarts() {
    final starts = <int>{};
    DateTime? latest;
    for (final (index, message) in messages.indexed) {
      final day = DateUtils.dateOnly(message.createdAt);
      if (latest == null || day.isAfter(latest)) {
        starts.add(index);
        latest = day;
      }
    }
    return starts;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dayStarts = _dayStarts();
    // Reversed, so that it starts at the newest and a short chat sits low.
    return ListView.builder(
      controller: controller,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(_side, 0, _side, _bottom),
      itemCount: messages.length + (header == null ? 0 : 1),
      itemBuilder: (context, index) {
        if (index == messages.length) return header;
        final at = messages.length - 1 - index;
        final message = messages[at];
        final newDay = dayStarts.contains(at);
        final mine = message.senderId != peerId;
        final gap = newDay
            ? _belowDay
            : messages[at - 1].senderId == message.senderId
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
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            SizedBox(height: gap),
            MessageBubble(
              message: message,
              mine: mine,
              sender: mine ? 'You' : peerName ?? 'Friend',
              onDiscard: () => onDiscard(message.id),
            ),
          ],
        );
      },
    );
  }
}
