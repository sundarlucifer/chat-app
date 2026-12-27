import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:material_ui/material_ui.dart';

/// An error or notice shaped like a received message, with an optional action.
class SystemMessage extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.success = false,
    this.info = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Colors the icon for good news instead of an error.
  final bool success;

  /// Colors the icon for news that is neither good nor an error.
  final bool info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = message;
    final action = actionLabel;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: AppRadii.system,
      ),
      child: Padding(
        // The action's tap target supplies the bottom space.
        padding: EdgeInsets.fromLTRB(18, 12, 16, action == null ? 12 : 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 20,
              color: success
                  ? theme.extension<AppColors>()!.success
                  : info
                  ? theme.colorScheme.secondary
                  : theme.colorScheme.error,
            ),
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
                  if (text != null)
                    Text(
                      text,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (action != null)
                    TextLink(label: action, onPressed: onAction),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
