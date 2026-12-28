import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A filled text field with its label inside and its error or helper below.
///
/// The look comes from the theme's `inputDecorationTheme`.
class AppTextField extends StatelessWidget {
  const new({
    required this.label,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.hintText,
    this.helperText,
    this.errorText,
    this.suffixIcon,
    this.obscureText = false,
    this.enableSuggestions = true,
    this.enabled = true,
    this.readOnly = false,
    this.hasError = false,
    this.helperIsError = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.prefixText,
    this.inputFormatters,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? hintText;
  final String? helperText;

  /// Shown instead of [helperText], with the error outline.
  final String? errorText;

  final Widget? suffixIcon;
  final bool obscureText;

  /// Whether the keyboard may suggest words from what was typed.
  final bool enableSuggestions;
  final bool enabled;

  /// Keeps the enabled look but takes no input.
  final bool readOnly;

  /// Shows the error outline with no text under the field, for an error that
  /// is explained elsewhere.
  final bool hasError;

  /// Colors [helperText] as an error without putting the field in the error
  /// state, for a failure that is not about the value.
  final bool helperIsError;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Always shown before the value, such as "@". Looks like a placeholder
  /// while [controller] is empty.
  final String? prefixText;

  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final valueStyle = Theme.of(context).textTheme.bodyLarge!;
    final suffix = suffixIcon;
    final prefixColor = (controller?.text.isEmpty ?? true)
        ? Theme.of(context).extension<AppColors>()!.placeholder
        : valueStyle.color!;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      obscureText: obscureText,
      enabled: enabled,
      readOnly: readOnly,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      autocorrect: false,
      enableSuggestions: enableSuggestions,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorErrorColor: Theme.of(context).colorScheme.primary,
      inputFormatters: inputFormatters,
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
        prefixText: prefixText,
        prefixStyle: valueStyle.copyWith(
          color: enabled
              ? prefixColor
              : prefixColor.withValues(alpha: AppTheme.disabledOpacity),
        ),
        helperText: helperText,
        helperStyle: helperIsError
            ? Theme.of(context).textTheme.bodySmall!
                  .copyWith(color: Theme.of(context).colorScheme.error)
            : null,
        errorText: errorText,
        error: hasError && errorText == null ? const SizedBox.shrink() : null,
        suffixIcon: enabled || suffix == null
            ? suffix
            : Opacity(opacity: AppTheme.disabledOpacity, child: suffix),
      ),
    );
  }
}
