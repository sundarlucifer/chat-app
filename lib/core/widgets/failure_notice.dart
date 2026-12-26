import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:material_ui/material_ui.dart';

/// The offline or server error notice, with "Try again" (Q68).
class FailureNotice extends StatelessWidget {
  const new({
    required this.kind,
    required this.onRetry,
    this.unexpectedMessage = "That's on our side. Try again.",
    super.key,
  });

  final AppErrorKind kind;
  final VoidCallback onRetry;

  /// The text under "Something went wrong".
  final String unexpectedMessage;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (kind) {
      AppErrorKind.network => (
        Icons.wifi_off,
        'No connection',
        "You can continue once you're back online.",
      ),
      AppErrorKind.unexpected => (
        Icons.error_outline,
        'Something went wrong',
        unexpectedMessage,
      ),
    };
    return SystemMessage(
      icon: icon,
      title: title,
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}
