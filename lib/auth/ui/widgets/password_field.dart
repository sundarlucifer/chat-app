import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// A password input with a button that shows or hides what was typed.
class PasswordField extends StatefulWidget {
  const new({
    required this.controller,
    this.label = 'Password',
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.readOnly = false,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final bool readOnly;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _show = false;

  // Skipped so the keyboard's Next goes to the following field, not the eye.
  final FocusNode _toggleFocus = FocusNode(skipTraversal: true);

  @override
  void dispose() {
    _toggleFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      controller: widget.controller,
      obscureText: !_show,
      enableSuggestions: false,
      helperText: widget.helperText,
      errorText: widget.errorText,
      suffixIcon: IconButton(
        focusNode: _toggleFocus,
        tooltip: _show ? 'Hide password' : 'Show password',
        icon: Icon(
          _show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
          // Stays muted when the field is in error.
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        onPressed: widget.enabled ? () => setState(() => _show = !_show) : null,
      ),
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }
}
