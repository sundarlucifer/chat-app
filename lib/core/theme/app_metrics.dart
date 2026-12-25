import 'package:material_ui/material_ui.dart';

/// Shared spacing from `design/tokens.md`, in dp.
abstract final class AppSpacing {
  /// Screen side padding.
  static const double screen = 24;

  /// Gap between form fields.
  static const double fieldGap = 12;

  /// Margin above a screen's main button.
  static const double buttonTop = 24;
}

/// Shared shapes from `design/tokens.md`.
abstract final class AppRadii {
  static const double input = 16;

  /// Like a sent message: the tail is bottom right.
  static const BorderRadius sent = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(24),
    bottomLeft: Radius.circular(24),
    bottomRight: Radius.circular(6),
  );

  /// The avatar, shaped like a received message: the tail is bottom left.
  static const BorderRadius avatar = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(24),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(24),
  );
}
