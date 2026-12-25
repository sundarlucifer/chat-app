import 'package:chat_app/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A filled text field with its label inside and its error or helper below.
///
/// The look comes from the theme's `inputDecorationTheme`.
class AppTextField extends StatelessWidget {
  const new({
    required this.label,
    this.controller,
    this.focusNode,
    this.hintText,
    this.helperText,
    this.errorText,
    this.suffixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? helperText;

  /// Shown instead of [helperText], with the error outline.
  final String? errorText;

  final Widget? suffixIcon;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final valueStyle = Theme.of(context).textTheme.bodyLarge!;
    final suffix = suffixIcon;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      autocorrect: false,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: enabled
          ? valueStyle
          : valueStyle.copyWith(
              color: valueStyle.color!.withValues(
                alpha: AppTheme.disabledOpacity,
              ),
            ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        helperText: helperText,
        errorText: errorText,
        suffixIcon: enabled || suffix == null
            ? suffix
            : Opacity(opacity: AppTheme.disabledOpacity, child: suffix),
      ),
    );
  }
}
