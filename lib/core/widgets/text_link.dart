import 'package:chat_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// An accent-colored text action, such as "Try again".
class TextLink extends StatelessWidget {
  const new({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        disabledForegroundColor: theme.extension<AppColors>()!.disabled,
        textStyle: theme.textTheme.bodyMedium!.copyWith(
          fontWeight: onPressed == null ? FontWeight.w600 : FontWeight.w700,
        ),
        minimumSize: const Size.square(48),
        padding: EdgeInsets.zero,
        alignment: AlignmentDirectional.centerStart,
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
      ),
      child: Text(label),
    );
  }
}
