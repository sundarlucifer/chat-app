import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/chat/ui/widgets/message_bubble.dart';
import 'package:chat_app/chat/ui/widgets/new_messages_pill.dart';
import 'package:material_ui/material_ui.dart';

/// The messages of a chat, newest at the bottom, with a separator per day.
///
/// It follows new messages only while at the bottom. Scrolled up, the ones that
/// arrive go below without moving what is on screen, and a pill counts them.
class MessageList extends StatefulWidget {
  const new({
    required this.messages,
    required this.peerId,
    required this.peerName,
    required this.onDiscard,
    this.header,
    super.key,
  });

  /// Oldest first.
  final List<ChatMessage> messages;
  final String peerId;
  final String? peerName;

  /// Called with the ID of an unsent message to drop.
  final ValueChanged<String> onDiscard;

  /// Scrolls above the oldest message.
  final Widget? header;

  @override
  State<MessageList> createState() => MessageListState();
}

class MessageListState extends State<MessageList> {
  static const double _side = 16;
  static const double _bottom = 8;
  static const double _sameSenderGap = 4;
  static const double _senderGap = 12;
  static const double _aboveDay = 16;
  static const double _belowDay = 12;
  static const double _pillBottom = 6;

  /// How far from the newest message still counts as being at the bottom.
  static const double _atBottomSlack = 8;

  static const Key _anchorKey = ValueKey('anchored');

  /// Its offset 0 is the newest of the anchored messages.
  final _scroll = ScrollController();

  /// The messages laid out upwards from offset 0. Later ones that are not in
  /// here are laid out downwards from it, out of view.
  late Set<String> _anchored;

  /// Set until the list is laid out again after a jump to the bottom: the
  /// extents it has until then are from before it.
  bool _jumped = false;

  bool get _atBottom =>
      _jumped ||
      !_scroll.hasClients ||
      _scroll.position.pixels <=
          _scroll.position.minScrollExtent + _atBottomSlack;

  @override
  void initState() {
    super.initState();
    _anchored = _ids();
  }

  @override
  void didUpdateWidget(MessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The position is still that of the messages from before the update.
    if (!_atBottom) return;
    _anchored = _ids();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Shows the newest message, and follows the ones after it.
  void jumpToBottom() {
    setState(() {
      _anchored = _ids();
      _jumped = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumped = false);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Set<String> _ids() => {for (final message in widget.messages) message.id};

  /// Once a scroll ends at the bottom, the messages below are anchored too.
  bool _onScrollEnd(ScrollEndNotification notification) {
    if (_atBottom && widget.messages.any((m) => !_anchored.contains(m.id))) {
      // The notification can arrive during layout.
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          if (mounted && _atBottom) jumpToBottom();
        })
        ..scheduleFrame();
    }
    return false;
  }

  /// The indexes of the messages that start a day. Unsent messages are last and
  /// keep the time they were written, so an earlier day can follow a later one
  /// and gets no separator.
  Set<int> _dayStarts() {
    final starts = <int>{};
    DateTime? latest;
    for (final (index, message) in widget.messages.indexed) {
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
    final messages = widget.messages;
    final header = widget.header;
    final dayStarts = _dayStarts();
    // Older pages are not anchored either, but come before every anchored one.
    final first = messages.indexWhere((m) => _anchored.contains(m.id));
    final anchored = <int>[];
    final arrived = <int>[];
    for (final (index, message) in messages.indexed) {
      final below =
          first >= 0 && index > first && !_anchored.contains(message.id);
      (below ? arrived : anchored).add(index);
    }
    final unseen = arrived
        .where((index) => messages[index].senderId == widget.peerId)
        .length;
    const sides = EdgeInsets.symmetric(horizontal: _side);
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: _bottom),
          child: NotificationListener<ScrollEndNotification>(
            onNotification: _onScrollEnd,
            // Reversed, so that it starts at the newest and a short chat sits
            // low.
            child: CustomScrollView(
              controller: _scroll,
              reverse: true,
              center: _anchorKey,
              slivers: [
                SliverPadding(
                  padding: sides,
                  sliver: SliverList.builder(
                    itemCount: arrived.length,
                    itemBuilder: (context, index) =>
                        _item(context, arrived[index], dayStarts),
                  ),
                ),
                SliverPadding(
                  key: _anchorKey,
                  padding: sides,
                  sliver: SliverList.builder(
                    itemCount: anchored.length + (header == null ? 0 : 1),
                    itemBuilder: (context, index) => index == anchored.length
                        ? header
                        : _item(
                            context,
                            anchored[anchored.length - 1 - index],
                            dayStarts,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (unseen > 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: _pillBottom,
            child: Center(
              child: NewMessagesPill(count: unseen, onTap: jumpToBottom),
            ),
          ),
      ],
    );
  }

  /// The message at [at], with what separates it from the one above.
  Widget _item(BuildContext context, int at, Set<int> dayStarts) {
    final theme = Theme.of(context);
    final message = widget.messages[at];
    final newDay = dayStarts.contains(at);
    final mine = message.senderId != widget.peerId;
    final gap = newDay
        ? _belowDay
        : widget.messages[at - 1].senderId == message.senderId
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
          sender: mine ? 'You' : widget.peerName ?? 'Friend',
          onDiscard: () => widget.onDiscard(message.id),
        ),
      ],
    );
  }
}
