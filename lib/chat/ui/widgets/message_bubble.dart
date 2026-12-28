import 'dart:async';

import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/ui/message_times.dart';
import 'package:chat_app/chat/ui/widgets/message_menu.dart';
import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A message with its time, or what stands for it while unsent. A long press
/// opens its menu.
class MessageBubble extends StatelessWidget {
  const new({
    required this.message,
    required this.mine,
    required this.sender,
    required this.onDiscard,
    super.key,
  });

  final ChatMessage message;
  final bool mine;

  /// Who wrote it, for screen readers: the side shows it on screen.
  final String sender;

  /// Drops the message, offered while it is unsent.
  final VoidCallback onDiscard;

  static const double _failedGap = 8;

  /// [context] is the bubble's own.
  Future<void> _openMenu(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Navigator.of(context, rootNavigator: true).context;
    final origin = box.localToGlobal(
      Offset.zero,
      ancestor: overlay.findRenderObject(),
    );
    final list =
        Scrollable.of(context).context.findRenderObject()! as RenderBox;
    final listOrigin = list.localToGlobal(
      Offset.zero,
      ancestor: overlay.findRenderObject(),
    );
    unawaited(Feedback.forLongPress(context));
    final action = await showMessageMenu(
      context,
      rect: origin & box.size,
      visible: listOrigin & list.size,
      bubble: _Bubble(message: message, mine: mine),
      radius: mine ? AppRadii.ownBubble : AppRadii.peerBubble,
      alignEnd: mine,
      canDiscard: message.status != MessageStatus.sent,
    );
    switch (action) {
      case MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: message.body));
      case MessageAction.discard:
        onDiscard();
      case null:
    }
  }

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        label: sender,
        onLongPressHint: 'Show options',
        child: Row(
          mainAxisAlignment: mine
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            Flexible(
              child: Builder(
                builder: (context) => GestureDetector(
                  onLongPress: () => unawaited(_openMenu(context)),
                  child: _Bubble(message: message, mine: mine),
                ),
              ),
            ),
            if (message.status == MessageStatus.failed) ...[
              const SizedBox(width: _failedGap),
              Icon(
                Icons.error_outline,
                color: Theme.of(context).colorScheme.error,
                semanticLabel: 'Not sent',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const new({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  static const double _maxWidth = 280;
  static const double _metaGap = 10;
  static const double _metaSize = 11;
  static const double _metaLineHeight = 15;
  static const double _textSize = 15;
  static const double _textLineHeight = 21;
  static const double _iconSize = 13;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme.titleSmall!.copyWith(
      fontWeight: FontWeight.w400,
      height: _textLineHeight / _textSize,
      color: mine ? scheme.onPrimary : scheme.onSurface,
    );
    final metaColor = mine
        ? theme.extension<AppColors>()!.onAccentMuted
        : scheme.onSurfaceVariant;
    final metaStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w400,
      fontSize: _metaSize,
      height: _metaLineHeight / _metaSize,
      color: metaColor,
    );
    final time = message.status == MessageStatus.sent
        ? messageTime(context, message.createdAt)
        : null;
    return Container(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: mine ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: mine ? AppRadii.ownBubble : AppRadii.peerBubble,
      ),
      // The body keeps room after its last word for what sits in the corner,
      // so that it moves to a new line rather than under it.
      child: Stack(
        children: [
          Text.rich(
            TextSpan(
              text: message.body,
              children: [
                if (time != null)
                  // Breaks only at the first space, taking the rest along.
                  TextSpan(
                    text: ' \u00a0\u00a0${time.replaceAll(' ', '\u00a0')}',
                    style: metaStyle.copyWith(
                      color: metaColor.withValues(alpha: 0),
                    ),
                  )
                else if (message.status == MessageStatus.pending)
                  const WidgetSpan(
                    child: SizedBox(width: _metaGap + _iconSize),
                  ),
              ],
            ),
            style: text,
            semanticsLabel: message.body,
          ),
          if (message.status != MessageStatus.failed)
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: time != null
                  ? Text(time, style: metaStyle)
                  : Icon(
                      Icons.schedule,
                      size: MediaQuery.textScalerOf(context).scale(_iconSize),
                      color: metaColor,
                      semanticLabel: 'Sending',
                    ),
            ),
        ],
      ),
    );
  }
}
