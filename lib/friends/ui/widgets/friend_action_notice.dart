import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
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
  _show(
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
void showRequestGoneNotice(BuildContext context, {String? message}) => _show(
  ScaffoldMessenger.of(context),
  SystemMessage(
    icon: Icons.info_outline,
    title: 'Request no longer exists',
    message: message,
    info: true,
  ),
  const Duration(seconds: 4),
);

void _show(ScaffoldMessengerState messenger, Widget notice, Duration duration) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: AppRadii.system,
            boxShadow: AppShadows.toast,
          ),
          child: notice,
        ),
        // Lets the shadow spread past the snack bar.
        clipBehavior: Clip.none,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          12,
        ),
      ),
    );
}
