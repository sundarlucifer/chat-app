import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The primary (accent, shaped like a sent message) or secondary (surface-2
/// pill) button.
///
/// The large size fills the width it is given, so it needs a bounded one. The
/// [small] size is for rows.
class AppButton extends StatelessWidget {
  const new primary({
    required this.label,
    required this.onPressed,
    this.inProgress = false,
    this.small = false,
    this.height = 56,
    super.key,
  }) : _primary = true;

  const new secondary({
    required this.label,
    required this.onPressed,
    this.inProgress = false,
    this.small = false,
    this.height = 56,
    super.key,
  }) : _primary = false;

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Covers the label with a spinner, keeping the width, and ignores taps.
  final bool inProgress;

  final bool small;

  /// The large size's height.
  final double height;

  final bool _primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final disabled = theme.extension<AppColors>()!.disabled;
    final fill = _primary ? scheme.primary : scheme.surfaceContainerHighest;
    final foreground = _primary ? scheme.onPrimary : scheme.onSurface;

    return FilledButton(
      onPressed: inProgress ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: fill,
        foregroundColor: foreground,
        // In progress keeps the enabled look.
        disabledBackgroundColor: inProgress
            ? fill
            : scheme.surfaceContainerHighest,
        disabledForegroundColor: disabled,
        textStyle: small
            ? theme.textTheme.labelMedium
            : theme.textTheme.labelLarge,
        minimumSize: small ? const Size(96, 36) : Size.fromHeight(height),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        shape: _primary
            ? const RoundedRectangleBorder(borderRadius: AppRadii.sent)
            : const StadiumBorder(),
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
            child: Text(label, textAlign: TextAlign.center),
          ),
          if (inProgress)
            _Spinner(label: label, color: foreground, size: small ? 16 : 22),
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const new({required this.label, required this.color, required this.size});

  final String label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: color,
        backgroundColor: color.withValues(alpha: 0.25),
        semanticsLabel: label,
      ),
    );
  }
}
