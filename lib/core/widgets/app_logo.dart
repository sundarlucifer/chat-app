import 'package:material_ui/material_ui.dart';

/// Two overlapping bubbles: the two people in a 1:1 chat.
class AppLogo extends StatelessWidget {
  const new({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(
        them: theme.colorScheme.secondary,
        you: theme.colorScheme.primary,
        gap: theme.scaffoldBackgroundColor,
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const new({required this.them, required this.you, required this.gap});

  /// The side of the square the paths are drawn in, from the mockups' SVG.
  static const _viewBox = 96.0;

  final Color them;
  final Color you;

  /// Outlines the front bubble, to separate the two.
  final Color gap;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _viewBox);
    const large = Radius.circular(22);
    const tail = Radius.circular(6);
    final back = Path()
      ..moveTo(30, 8)
      ..lineTo(46, 8)
      ..arcToPoint(const Offset(46, 52), radius: large)
      ..lineTo(14, 52)
      ..arcToPoint(const Offset(8, 46), radius: tail)
      ..lineTo(8, 30)
      ..arcToPoint(const Offset(30, 8), radius: large)
      ..close();
    final front = Path()
      ..moveTo(50, 36)
      ..lineTo(66, 36)
      ..arcToPoint(const Offset(88, 58), radius: large)
      ..lineTo(88, 82)
      ..arcToPoint(const Offset(82, 88), radius: tail)
      ..lineTo(50, 88)
      ..arcToPoint(const Offset(50, 36), radius: const Radius.circular(26))
      ..close();
    canvas
      ..drawPath(back, Paint()..color = them)
      ..drawPath(front, Paint()..color = you)
      ..drawPath(
        front,
        Paint()
          ..color = gap
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.them != them || old.you != you || old.gap != gap;
}
