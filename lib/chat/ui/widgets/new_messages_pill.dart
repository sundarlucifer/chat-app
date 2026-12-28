import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Counts the messages that arrived below what is on screen. A tap goes to
/// them.
class NewMessagesPill extends StatelessWidget {
  const new({required this.count, required this.onTap, super.key});

  final int count;
  final VoidCallback onTap;

  static const double _height = 36;
  static const double _iconSize = 18;

  /// Makes up the tap target around the pill.
  static const double _around = 6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: _around),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: scheme.secondary,
              shape: const StadiumBorder(),
              shadows: AppShadows.pill,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _height),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(
                      Icons.arrow_downward,
                      size: _iconSize,
                      color: scheme.onSecondary,
                    ),
                    Flexible(
                      child: Text(
                        count == 1 ? '1 new message' : '$count new messages',
                        style: theme.textTheme.labelMedium!.copyWith(
                          color: scheme.onSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
