import 'package:flutter/widgets.dart';

/// Tells the routes of a nested navigator whether the route that holds that
/// navigator is on top. `ModalRoute.isCurrentOf` only sees the nearest one, so
/// it misses what the root navigator puts over them, such as a dialog.
class EnclosingRoute extends StatelessWidget {
  /// Goes in a `ShellRoute`'s builder, above its navigator.
  const new({required this.child, super.key});

  final Widget child;

  /// Whether the enclosing route is on top, or there is none. The caller is
  /// rebuilt when that changes.
  static bool isCurrentOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Current>()?.value ?? true;

  @override
  Widget build(BuildContext context) =>
      _Current(value: ModalRoute.isCurrentOf(context) ?? true, child: child);
}

class _Current extends InheritedWidget {
  const new({required this.value, required super.child});

  final bool value;

  @override
  bool updateShouldNotify(_Current oldWidget) => value != oldWidget.value;
}
