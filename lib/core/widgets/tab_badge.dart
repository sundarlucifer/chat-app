import 'package:material_ui/material_ui.dart';

/// A tab icon with a count badge, hidden at zero.
class TabBadge extends StatelessWidget {
  const new({
    required this.count,
    required this.child,
    this.maxCount = 999,
    super.key,
  });

  final int count;

  /// The highest number shown; above it the badge adds a "+".
  final int maxCount;

  /// The tab icon, 24 square.
  final Widget child;

  // From the icon's edges, which puts the badge 10 inside the right edge of
  // the selected tab's indicator and 2 above it (design/tokens.md).
  static const double _right = -10;
  static const double _top = -6;

  // The limit NavigationBar puts on its labels. Up to it the badge keeps its
  // height of 20; beyond it, it grows left and down over the icon.
  static const double _maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      // Anchored on the right, so that a wider number grows to the left. A
      // Badge around the icon would anchor its left edge.
      Positioned(
        right: _right,
        top: _top,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTextScale,
          child: Badge.count(
            count: count,
            maxCount: maxCount,
            isLabelVisible: count > 0,
          ),
        ),
      ),
    ],
  );
}
