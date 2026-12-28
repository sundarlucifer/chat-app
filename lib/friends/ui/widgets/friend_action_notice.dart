import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/floating_notice.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:material_ui/material_ui.dart';

/// A friend action that failed, floating above the bottom edge or the tabs.
void showFailedActionNotice(
  BuildContext context,
  AppErrorKind kind, {
  required VoidCallback onRetry,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final (icon, title) = switch (kind) {
    AppErrorKind.network => (Icons.wifi_off, 'No connection'),
    AppErrorKind.unexpected => (Icons.error_outline, 'Something went wrong'),
  };
  showFloatingNotice(
    messenger,
    SystemMessage(
      icon: icon,
      title: title,
      actionLabel: 'Try again',
      onAction: () {
        messenger.hideCurrentSnackBar();
        onRetry();
      },
    ),
    // Long enough to reach "Try again".
    const Duration(seconds: 8),
  );
}

/// The request an action was about had already been cancelled or answered.
void showRequestGoneNotice(BuildContext context, {String? message}) =>
    showFloatingNotice(
      ScaffoldMessenger.of(context),
      SystemMessage(
        icon: Icons.info_outline,
        title: 'Request no longer exists',
        message: message,
        info: true,
      ),
      const Duration(seconds: 4),
    );
