import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// A rounded outline that keeps the label inside the field.
///
/// Material's `OutlineInputBorder` moves the floating label onto the outline;
/// the design has it inside the fill, which needs [isOutline] to be false.
class AppInputBorder extends InputBorder {
  const new({super.borderSide = BorderSide.none});

  static const _radius = BorderRadius.all(Radius.circular(AppRadii.input));

  @override
  bool get isOutline => false;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  AppInputBorder copyWith({BorderSide? borderSide}) =>
      AppInputBorder(borderSide: borderSide ?? this.borderSide);

  @override
  AppInputBorder scale(double t) =>
      AppInputBorder(borderSide: borderSide.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is AppInputBorder
      ? AppInputBorder(borderSide: BorderSide.lerp(a.borderSide, borderSide, t))
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is AppInputBorder
      ? AppInputBorder(borderSide: BorderSide.lerp(borderSide, b.borderSide, t))
      : super.lerpTo(b, t);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_radius.toRRect(rect));

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none) return;
    canvas.drawRRect(
      _radius.toRRect(rect).deflate(borderSide.width / 2),
      borderSide.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppInputBorder && other.borderSide == borderSide;

  @override
  int get hashCode => borderSide.hashCode;
}
