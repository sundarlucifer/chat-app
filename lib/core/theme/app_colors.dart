import 'package:material_ui/material_ui.dart';

/// The color tokens with no [ColorScheme] slot (`design/tokens.md`).
class AppColors extends ThemeExtension<AppColors> {
  const new({
    required this.success,
    required this.disabled,
    required this.placeholder,
    required this.avatar,
    required this.onAccentMuted,
  });

  final Color success;

  /// Label of a disabled button or link.
  final Color disabled;

  final Color placeholder;

  /// Fill of the initials avatar.
  final Color avatar;

  /// Supporting text on accent, such as the time in a sent message.
  final Color onAccentMuted;

  @override
  AppColors copyWith({
    Color? success,
    Color? disabled,
    Color? placeholder,
    Color? avatar,
    Color? onAccentMuted,
  }) => AppColors(
    success: success ?? this.success,
    disabled: disabled ?? this.disabled,
    placeholder: placeholder ?? this.placeholder,
    avatar: avatar ?? this.avatar,
    onAccentMuted: onAccentMuted ?? this.onAccentMuted,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      success: Color.lerp(success, other.success, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      placeholder: Color.lerp(placeholder, other.placeholder, t)!,
      avatar: Color.lerp(avatar, other.avatar, t)!,
      onAccentMuted: Color.lerp(onAccentMuted, other.onAccentMuted, t)!,
    );
  }
}
