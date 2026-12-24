import 'package:chat_app/core/widgets/centered_scroll_view.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:material_ui/material_ui.dart';

/// A screen with nothing to list yet, with an optional way forward.
class EmptyView extends StatelessWidget {
  const new({
    required this.title,
    required this.message,
    this.illustration,
    this.actionLabel,
    this.onAction,
    super.key,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An action needs both a label and a callback.',
       );

  final String title;
  final String message;
  final Widget? illustration;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CenteredScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null) ...[
            illustration!,
            const SizedBox(height: 28),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 6),
            TextLink(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}
