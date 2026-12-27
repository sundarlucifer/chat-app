import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The one confirmation before something destructive. True when confirmed;
/// Cancel and dismissing it are both false. With [cancellable] off, neither is
/// offered.
Future<bool> showDestructiveDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool cancellable = true,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: cancellable,
      builder: (context) => PopScope(
        canPop: cancellable,
        child: DestructiveDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancellable: cancellable,
          onConfirm: () => Navigator.pop(context, true),
          onCancel: () => Navigator.pop(context, false),
        ),
      ),
    ) ??
    false;

/// The dialog of [showDestructiveDialog]. Use it directly when the action runs
/// with the dialog still open, to show it in progress or failed.
class DestructiveDialog extends StatelessWidget {
  const new({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onConfirm,
    required this.onCancel,
    this.cancellable = true,
    this.inProgress = false,
    this.notice,
    super.key,
  });

  final String title;
  final String message;
  final String confirmLabel;

  /// Null disables the confirm button.
  final VoidCallback? onConfirm;

  /// Null ignores taps on Cancel, which keeps its look.
  final VoidCallback? onCancel;

  /// Whether there is a Cancel button at all.
  final bool cancellable;

  /// Covers the confirm label with a spinner and ignores taps on it.
  final bool inProgress;

  /// Why the action failed or can't be taken, shown under the message.
  final ({IconData icon, String text})? notice;

  static const double _buttonHeight = 44;
  static const double _buttonWidth = 120;
  static const double _fontSize = 14;
  static const double _spinnerSize = 22;
  static const double _noticeIconSize = 20;
  static const double _noticeGap = 8;
  static const double _noticeFontSize = 13;
  static const double _noticeLineHeight = 20;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.labelLarge!.copyWith(fontSize: _fontSize);
    // Dark like the accent button's text, as designed.
    final foreground = scheme.onPrimary;
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: notice == null
          ? Text(message)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        notice!.icon,
                        size: _noticeIconSize,
                        color: scheme.error,
                      ),
                      const SizedBox(width: _noticeGap),
                      Expanded(
                        child: Text(
                          notice!.text,
                          style: theme.textTheme.bodyMedium!.copyWith(
                            fontSize: _noticeFontSize,
                            height: _noticeLineHeight / _noticeFontSize,
                            color: scheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      actions: [
        if (cancellable)
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(
              textStyle: textStyle,
              disabledForegroundColor: scheme.primary,
            ),
            child: const Text('Cancel'),
          ),
        FilledButton(
          onPressed: inProgress ? null : onConfirm,
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: foreground,
            // In progress keeps the enabled look.
            disabledBackgroundColor: inProgress
                ? scheme.error
                : scheme.surfaceContainerHighest,
            disabledForegroundColor: theme.extension<AppColors>()!.disabled,
            textStyle: textStyle,
            minimumSize: const Size(_buttonWidth, _buttonHeight),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.dialogButton,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Stays laid out so the button holds its width.
              Visibility(
                visible: !inProgress,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Text(confirmLabel),
              ),
              if (inProgress)
                SizedBox.square(
                  dimension: _spinnerSize,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: foreground,
                    backgroundColor: foreground.withValues(alpha: 0.25),
                    semanticsLabel: confirmLabel,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
