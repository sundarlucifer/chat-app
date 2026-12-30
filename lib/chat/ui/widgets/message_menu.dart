import 'dart:math';

import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// What can be done with a held message.
enum MessageAction { copy, discard }

/// Dims the screen around the held [bubble], which covers [rect] of it, and
/// offers what can be done with it. Only what is inside [visible], the area of
/// the list, is kept bright, plus room for the ring below it. Null if
/// dismissed.
///
/// The keyboard stays as it is, so that the bubble does not move away.
Future<MessageAction?> showMessageMenu(
  BuildContext context, {
  required Rect rect,
  required Rect visible,
  required Widget bubble,
  required BorderRadius radius,
  required bool alignEnd,
  required bool canDiscard,
}) => Navigator.of(context, rootNavigator: true).push(
  RawDialogRoute<MessageAction>(
    requestFocus: false,
    barrierColor: Theme.of(context).dialogTheme.barrierColor,
    barrierLabel: 'Dismiss',
    pageBuilder: (context, _, _) => _MessageMenu(
      rect: rect,
      visible: visible,
      bubble: bubble,
      radius: radius,
      alignEnd: alignEnd,
      canDiscard: canDiscard,
    ),
  ),
);

class _MessageMenu extends StatelessWidget {
  const new({
    required this.rect,
    required this.visible,
    required this.bubble,
    required this.radius,
    required this.alignEnd,
    required this.canDiscard,
  });

  final Rect rect;
  final Rect visible;
  final Widget bubble;
  final BorderRadius radius;
  final bool alignEnd;
  final bool canDiscard;

  static const double _ringWidth = 2;
  static const double _ringGap = 2;
  static const double _minWidth = 176;
  static const double _padding = 8;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const ring = _ringWidth + _ringGap;
    final ringed = rect.inflate(ring);
    // The newest bubble ends where the list does, so its ring reaches into the
    // gap above the composer. Not at the top, where the app bar is.
    final clip = Rect.fromLTRB(
      visible.left,
      visible.top,
      visible.right,
      visible.bottom + ring,
    );
    return Stack(
      children: [
        // A part scrolled out of the list stays hidden. The copy takes no
        // taps, so that one on it dismisses, and is not read out a second time.
        Positioned.fromRect(
          rect: clip,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: ringed.shift(-clip.topLeft),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: scheme.onSurface,
                          width: _ringWidth,
                        ),
                        borderRadius: radius + BorderRadius.circular(ring),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(ring),
                        child: Material(
                          type: MaterialType.transparency,
                          child: bubble,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _MenuLayout(
            anchor: ringed.intersect(clip),
            alignEnd: alignEnd,
            insets:
                MediaQuery.paddingOf(context) +
                MediaQuery.viewInsetsOf(context),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              borderRadius: AppRadii.menu,
              boxShadow: AppShadows.menu,
            ),
            child: Material(
              color: scheme.surfaceContainerHighest,
              borderRadius: AppRadii.menu,
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: _minWidth),
                child: IntrinsicWidth(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: _padding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _MenuItem(
                          icon: Icons.content_copy_outlined,
                          label: 'Copy text',
                          color: scheme.onSurface,
                          action: MessageAction.copy,
                        ),
                        if (canDiscard)
                          _MenuItem(
                            icon: Icons.delete_outline,
                            label: 'Discard',
                            color: scheme.error,
                            action: MessageAction.discard,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.color,
    required this.action,
  });

  final IconData icon;
  final String label;
  final Color color;
  final MessageAction action;

  static const double _minHeight = 48;
  static const double _iconSize = 18;
  static const double _side = 16;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => Navigator.of(context).pop(action),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _side),
        child: Row(
          children: [
            Icon(icon, size: _iconSize, color: color),
            const SizedBox(width: _gap),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall!
                    .copyWith(fontWeight: FontWeight.w600, color: color),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Puts the menu above [anchor], or below it where there is no room, on the
/// side of the message and always within the screen.
class _MenuLayout extends SingleChildLayoutDelegate {
  const new({
    required this.anchor,
    required this.alignEnd,
    required this.insets,
  });

  final Rect anchor;
  final bool alignEnd;
  final EdgeInsets insets;

  static const double _margin = 12;
  static const double _gap = 8;

  EdgeInsets get _bounds => insets + const EdgeInsets.all(_margin);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.deflate(_bounds).loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final area = _bounds.deflateRect(Offset.zero & size);
    final above = anchor.top - _gap - childSize.height;
    final top = above >= area.top ? above : anchor.bottom + _gap;
    final left = alignEnd ? anchor.right - childSize.width : anchor.left;
    return Offset(
      left.clamp(area.left, max(area.left, area.right - childSize.width)),
      top.clamp(area.top, max(area.top, area.bottom - childSize.height)),
    );
  }

  @override
  bool shouldRelayout(_MenuLayout old) =>
      anchor != old.anchor || alignEnd != old.alignEnd || insets != old.insets;
}
