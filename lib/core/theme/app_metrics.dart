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

/// Shared sizes from `design/tokens.md`, in dp.
abstract final class AppSizes {
  /// Height of an app bar.
  static const double toolbar = 64;
}

/// Shared shapes from `design/tokens.md`.
abstract final class AppRadii {
  static const double input = 16;

  /// The message field.
  static const BorderRadius composer = BorderRadius.all(Radius.circular(24));

  /// Like a sent message: the tail is bottom right.
  static const BorderRadius sent = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(24),
    bottomLeft: Radius.circular(24),
    bottomRight: Radius.circular(6),
  );

  /// A message the user sent: the tail is bottom right.
  static const BorderRadius ownBubble = BorderRadius.only(
    topLeft: Radius.circular(20),
    topRight: Radius.circular(20),
    bottomLeft: Radius.circular(20),
    bottomRight: Radius.circular(6),
  );

  /// A received message: the tail is bottom left.
  static const BorderRadius peerBubble = BorderRadius.only(
    topLeft: Radius.circular(20),
    topRight: Radius.circular(20),
    bottomLeft: Radius.circular(6),
    bottomRight: Radius.circular(20),
  );

  /// The outlined chip for an error inside a thread.
  static const BorderRadius chip = BorderRadius.all(Radius.circular(16));

  /// The selected tab's indicator.
  static const BorderRadius tabIndicator = BorderRadius.only(
    topLeft: Radius.circular(16),
    topRight: Radius.circular(16),
    bottomLeft: Radius.circular(16),
    bottomRight: Radius.circular(4),
  );

  /// Like a received message, for errors and notices.
  static const BorderRadius system = BorderRadius.only(
    topLeft: Radius.circular(20),
    topRight: Radius.circular(20),
    bottomLeft: Radius.circular(6),
    bottomRight: Radius.circular(20),
  );

  static const BorderRadius dialog = BorderRadius.only(
    topLeft: Radius.circular(28),
    topRight: Radius.circular(28),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(28),
  );

  static const BorderRadius dialogButton = BorderRadius.only(
    topLeft: Radius.circular(20),
    topRight: Radius.circular(20),
    bottomLeft: Radius.circular(20),
    bottomRight: Radius.circular(6),
  );

  /// The avatar, shaped like a received message: the tail is bottom left.
  static const BorderRadius avatar = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(24),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(24),
  );

  /// The small avatar in a chat's app bar.
  static const BorderRadius avatarSmall = BorderRadius.only(
    topLeft: Radius.circular(18),
    topRight: Radius.circular(18),
    bottomLeft: Radius.circular(6),
    bottomRight: Radius.circular(18),
  );

  /// The large avatar on a search result.
  static const BorderRadius avatarLarge = BorderRadius.only(
    topLeft: Radius.circular(36),
    topRight: Radius.circular(36),
    bottomLeft: Radius.circular(12),
    bottomRight: Radius.circular(36),
  );

  /// The menu over a held message.
  static const BorderRadius menu = BorderRadius.all(Radius.circular(16));

  /// The search result card, shaped like a received message.
  static const BorderRadius card = BorderRadius.only(
    topLeft: Radius.circular(28),
    topRight: Radius.circular(28),
    bottomLeft: Radius.circular(8),
    bottomRight: Radius.circular(28),
  );
}

/// Shared shadows from `design/tokens.md`.
abstract final class AppShadows {
  /// Under a notice that floats over the screen.
  static const List<BoxShadow> toast = [
    BoxShadow(color: Color(0xaa000000), offset: Offset(0, 12), blurRadius: 32),
  ];

  /// Under a popup menu.
  static const List<BoxShadow> menu = toast;

  /// Under the "new messages" pill of a chat.
  static const List<BoxShadow> pill = [
    BoxShadow(color: Color(0x88000000), offset: Offset(0, 6), blurRadius: 20),
  ];
}
