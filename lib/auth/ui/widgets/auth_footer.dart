import 'package:chat_app/core/widgets/text_link.dart';
import 'package:material_ui/material_ui.dart';

/// The way out at the bottom of an auth screen: a question and a link.
class AuthFooter extends StatelessWidget {
  const new({
    required this.question,
    required this.action,
    required this.onPressed,
    super.key,
  });

  final String question;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          question,
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        TextLink(
          label: action,
          onPressed: onPressed,
          alignment: Alignment.center,
        ),
      ],
    );
  }
}
