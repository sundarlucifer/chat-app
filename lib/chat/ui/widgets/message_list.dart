import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/chat/ui/widgets/message_bubble.dart';
import 'package:chat_app/chat/ui/widgets/new_messages_pill.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// The messages of a chat, newest at the bottom, with a separator per day.
///
/// It follows new messages only while at the bottom. Scrolled up, the ones that
/// arrive go below without moving what is on screen, and a pill counts them.
/// Unsent messages stay under them.
///
/// "Seen" is under the newest sent message of mine that the partner has read.
///
/// It reports through [onRead] what has been seen at the bottom.
class MessageList extends StatefulWidget {
  const new({
    required this.messages,
    required this.peerId,
    required this.peerName,
    required this.peerReadSeq,
    required this.onDiscard,
    required this.onRead,
    this.header,
    super.key,
  });

  /// Oldest first.
  final List<ChatMessage> messages;
  final String peerId;
  final String? peerName;

  /// How far the partner has read; 0 if nothing.
  final int peerReadSeq;

  /// Called with the ID of an unsent message to drop.
  final ValueChanged<String> onDiscard;

  /// Called with the highest sequence number shown while at the bottom, and
  /// with null while scrolled up. The same value may come again.
  final ValueChanged<int?> onRead;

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
  static const double _seenTop = 4;
  static const double _seenRight = 4;
  static const String _seen = 'Seen';

  /// How far from the newest message still counts as being at the bottom.
  static const double _atBottomSlack = 8;

  static const Key _anchorKey = ValueKey('anchor');

  /// Its offset 0 is under the anchored messages.
  final _scroll = ScrollController();

  /// The messages laid out upwards from offset 0. Later ones that are not in
  /// here are laid out downwards from it, out of view.
  late Set<String> _anchored;

  /// The anchored messages that were unsent when anchored. Messages that arrive
  /// go above them, which moves them below offset 0. They are all laid out, in
  /// view or not, so that their heights are known when that happens.
  late Set<String> _unsent;

  /// The heights of the [_unsent] messages as last laid out.
  final _heights = <String, double>{};

  /// The render boxes of the messages that are laid out.
  final _boxes = <String, RenderBox>{};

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
    _anchor();
    _scroll.addListener(_report);
    _reportAfterLayout();
  }

  @override
  void didUpdateWidget(MessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The position is still that of the messages from before the update.
    if (!_atBottom) {
      _keepStill(oldWidget);
    } else {
      _anchor();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
    }
    _reportAfterLayout();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Shows the newest message, and follows the ones after it.
  void jumpToBottom() {
    setState(() {
      _anchor();
      _jumped = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumped = false);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _reportAfterLayout();
  }

  void _reportAfterLayout() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _report());

  void _report() {
    if (!mounted) return;
    int? highest;
    if (_atBottom) {
      for (final seq in widget.messages.map((m) => m.seq).nonNulls) {
        if (highest == null || seq > highest) highest = seq;
      }
    }
    widget.onRead(highest);
  }

  void _anchor() {
    _anchored = {for (final message in widget.messages) message.id};
    _unsent = {
      for (final message in widget.messages)
        if (message.status != MessageStatus.sent) message.id,
    };
    _heights.removeWhere((id, _) => !_unsent.contains(id));
  }

  /// The IDs of the [messages] that are laid out downwards from offset 0: those
  /// that arrived since anchoring, and the unsent ones after the first of them.
  Set<String> _below(List<ChatMessage> messages) {
    // Older pages are not anchored either, but come before every anchored one.
    final first = messages.indexWhere((m) => _anchored.contains(m.id));
    final below = <String>{};
    if (first < 0) return below;
    var arrived = false;
    for (final message in messages.skip(first + 1)) {
      if (!_anchored.contains(message.id)) {
        arrived = true;
        below.add(message.id);
      } else if (arrived && _unsent.contains(message.id)) {
        below.add(message.id);
      }
    }
    return below;
  }

  /// The ID of the message that "Seen" goes under, or null if there is none.
  static String? _seenId(MessageList list) {
    for (final message in list.messages.reversed) {
      final seq = message.seq;
      if (message.senderId != list.peerId &&
          message.status == MessageStatus.sent &&
          seq != null &&
          seq <= list.peerReadSeq) {
        return message.id;
      }
    }
    return null;
  }

  /// Unsent messages that cross offset 0 take their height with them, as does
  /// "Seen" when it moves, so the position moves by as much to leave what is
  /// being read where it is.
  void _keepStill(MessageList before) {
    if (!_scroll.hasClients) return;
    final was = _below(before.messages);
    final now = _below(widget.messages);
    var moved = 0.0;
    for (final message in widget.messages) {
      final id = message.id;
      if (!_unsent.contains(id) || was.contains(id) == now.contains(id)) {
        continue;
      }
      final height = _heights[id] ?? 0;
      moved += now.contains(id) ? height : -height;
    }
    var shift = -moved;
    final from = _seenId(before);
    final to = _seenId(widget);
    if (from != to) {
      final height = _seenHeight();
      if (from != null) shift -= _seenShift(from, height, was);
      if (to != null) shift += _seenShift(to, height, now);
    }
    if (shift != 0) _scroll.position.correctBy(shift);
  }

  /// How far the position has to move for "Seen", [height] tall, appearing
  /// under the message [id] to leave the screen as it is.
  ///
  /// Only for a message that is laid out and has the label's place off screen:
  /// one in [below] grows downwards, pushing on what is under it, and the
  /// others grow upwards. With the place on screen, what is above an arrived
  /// message and what is below any other stay.
  double _seenShift(String id, double height, Set<String> below) {
    final box = _boxes[id];
    if (box == null || !box.attached) return 0;
    // Where the bottom of the message is, in scroll offsets.
    final bottom = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0);
    final position = _scroll.position;
    if (below.contains(id)) {
      final screenTop = position.pixels + position.viewportDimension;
      return bottom.offset >= screenTop ? -height : 0;
    }
    return bottom.offset < position.pixels ? height : 0;
  }

  TextStyle _seenStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall!.copyWith(
      fontSize: 11,
      height: 20 / 11,
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );
  }

  /// The height "Seen" adds to its message.
  double _seenHeight() {
    final painter = TextPainter(
      text: TextSpan(
        text: _seen,
        style: DefaultTextStyle.of(context).style.merge(_seenStyle(context)),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return _seenTop + height;
  }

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
    final seenId = _seenId(widget);
    final below = _below(messages);
    final anchored = <int>[];
    final unsent = <int>[];
    final arrived = <int>[];
    for (final (index, message) in messages.indexed) {
      (below.contains(message.id)
              ? arrived
              : _unsent.contains(message.id)
              ? unsent
              : anchored)
          .add(index);
    }
    // With no sent message anchored, the ones that arrive come before every
    // anchored one, like an older page, and are not in [arrived]. There is no
    // older page of such a chat, so they are new all the same.
    final noneSent = _anchored.every(_unsent.contains);
    final unseen = messages
        .where(
          (m) =>
              m.senderId == widget.peerId &&
              (noneSent ? !_anchored.contains(m.id) : below.contains(m.id)),
        )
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
                        _item(context, arrived[index], dayStarts, seenId),
                  ),
                ),
                const SliverToBoxAdapter(
                  key: _anchorKey,
                  child: SizedBox.shrink(),
                ),
                SliverPadding(
                  padding: sides,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        for (final index in unsent)
                          _item(context, index, dayStarts, seenId),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: sides,
                  sliver: SliverList.builder(
                    itemCount: anchored.length + (header == null ? 0 : 1),
                    itemBuilder: (context, index) => index == anchored.length
                        ? header
                        : _item(
                            context,
                            anchored[anchored.length - 1 - index],
                            dayStarts,
                            seenId,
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
  Widget _item(
    BuildContext context,
    int at,
    Set<int> dayStarts,
    String? seenId,
  ) {
    final theme = Theme.of(context);
    final message = widget.messages[at];
    final newDay = dayStarts.contains(at);
    final mine = message.senderId != widget.peerId;
    final gap = newDay
        ? _belowDay
        : widget.messages[at - 1].senderId == message.senderId
        ? _sameSenderGap
        : _senderGap;
    return _HeightReporter(
      key: ValueKey(message.id),
      onLayout: (box) => _boxes[message.id] = box,
      onDetach: (box) {
        if (_boxes[message.id] == box) _boxes.remove(message.id);
      },
      onHeight: (height) {
        if (_unsent.contains(message.id)) _heights[message.id] = height;
      },
      child: Column(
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
          if (message.id == seenId)
            Padding(
              padding: const EdgeInsets.only(top: _seenTop, right: _seenRight),
              child: Text(
                _seen,
                textAlign: TextAlign.right,
                style: _seenStyle(context),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reports the height of [child] each time it is laid out.
class _HeightReporter extends SingleChildRenderObjectWidget {
  const new({
    required this.onLayout,
    required this.onDetach,
    required this.onHeight,
    required super.child,
    super.key,
  });

  final ValueChanged<RenderBox> onLayout;
  final ValueChanged<RenderBox> onDetach;
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeightReporter(onLayout, onDetach, onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeightReporter renderObject,
  ) => renderObject
    ..onLayout = onLayout
    ..onDetach = onDetach
    ..onHeight = onHeight;
}

class _RenderHeightReporter extends RenderProxyBox {
  new(this.onLayout, this.onDetach, this.onHeight);

  ValueChanged<RenderBox> onLayout;
  ValueChanged<RenderBox> onDetach;
  ValueChanged<double> onHeight;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    // It may come back without being laid out again.
    if (hasSize) onLayout(this);
  }

  @override
  void detach() {
    onDetach(this);
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    onLayout(this);
    onHeight(size.height);
  }
}
