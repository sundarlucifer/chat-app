import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The initials of a display name; the app has no profile photos.
class InitialsAvatar extends StatelessWidget {
  const new({required this.name, this.large = false, super.key});

  static const double _size = 48;
  static const double _largeSize = 72;
  static const double _largeFontSize = 24;

  final String name;

  /// The size on a search result.
  final bool large;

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
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: large ? _largeSize : _size,
        height: large ? _largeSize : _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.extension<AppColors>()!.avatar,
          borderRadius: large ? AppRadii.avatarLarge : AppRadii.avatar,
        ),
        // The box has a fixed size, so large system text must not clip.
        child: Text(
          initialsOf(name),
          textScaler: TextScaler.noScaling,
          style: theme.textTheme.titleMedium!.copyWith(
            color: theme.colorScheme.secondary,
            fontSize: large ? _largeFontSize : null,
            fontVariations: large
                ? const [FontVariation('opsz', _largeFontSize)]
                : null,
          ),
        ),
      ),
    );
  }
}
