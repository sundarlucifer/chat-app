import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/centered_scroll_view.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:material_ui/material_ui.dart';

/// A screen that failed to load, shaped like a received message, with
/// "Try again" (Q68).
class ErrorView extends StatelessWidget {
  const new({required this.kind, required this.onRetry, super.key});

  final AppErrorKind kind;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: AppRadii.system,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 16, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.error),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      message,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    TextLink(label: 'Try again', onPressed: onRetry),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
