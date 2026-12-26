import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The one confirmation before something destructive. True when confirmed;
/// Cancel and dismissing it are both false.
Future<bool> showDestructiveDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _DestructiveDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
      ),
    ) ??
    false;

class _DestructiveDialog extends StatelessWidget {
  const new({
    required this.title,
    required this.message,
    required this.confirmLabel,
  });

  final String title;
  final String message;
  final String confirmLabel;

  static const double _buttonHeight = 44;
  static const double _fontSize = 14;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.labelLarge!.copyWith(fontSize: _fontSize);
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(textStyle: textStyle),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            // Dark like the accent button's text, as designed.
            foregroundColor: scheme.onPrimary,
            textStyle: textStyle,
            minimumSize: const Size(0, _buttonHeight),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.dialogButton,
            ),
          ),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
