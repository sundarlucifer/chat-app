import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Where an avatar appears.
enum AvatarSize {
  /// A chat's app bar.
  small(36, 13, AppRadii.avatarSmall),

  /// A list row.
  medium(48, null, AppRadii.avatar),

  /// A search result.
  large(72, 24, AppRadii.avatarLarge);

  new(this.side, this.fontSize, this.radius);

  final double side;

  /// Of the initials; null keeps the text style's own.
  final double? fontSize;
  final BorderRadius radius;
}

/// The initials of a display name; the app has no profile photos.
class InitialsAvatar extends StatelessWidget {
  const new({required this.name, this.size = AvatarSize.medium, super.key});

  final String name;
  final AvatarSize size;

  /// First letter of the first and last words, uppercased.
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) return '';
    final picked = words.length == 1
        ? [words.first]
        : [words.first, words.last];
    return picked.map((word) => word.characters.first).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fontSize = size.fontSize;
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: size.side,
        height: size.side,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.extension<AppColors>()!.avatar,
          borderRadius: size.radius,
        ),
        // The box has a fixed size, so large system text must not clip.
        child: Text(
          initialsOf(name),
          textScaler: TextScaler.noScaling,
          style: theme.textTheme.titleMedium!.copyWith(
            color: theme.colorScheme.secondary,
            fontSize: fontSize,
            fontVariations: fontSize == null
                ? null
                : [FontVariation('opsz', fontSize)],
          ),
        ),
      ),
    );
  }
}
