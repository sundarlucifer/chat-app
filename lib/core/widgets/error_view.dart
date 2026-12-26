import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/centered_scroll_view.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:material_ui/material_ui.dart';

/// A screen that failed to load, shaped like a received message, with
/// "Try again" (Q68).
class ErrorView extends StatelessWidget {
  const new({required this.kind, required this.onRetry, super.key});

  final AppErrorKind kind;
  final VoidCallback onRetry;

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
        "That's on our side.",
      ),
    };

    return CenteredScrollView(
      child: SystemMessage(
        icon: icon,
        title: title,
        message: message,
        actionLabel: 'Try again',
        onAction: onRetry,
      ),
    );
  }
}
