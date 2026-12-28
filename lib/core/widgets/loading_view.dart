import 'package:material_ui/material_ui.dart';

/// The first load of a screen with an empty cache (Q68). Cached data is never
/// replaced by this: beside it, [compact] marks a part still loading.
class LoadingView extends StatelessWidget {
  const new({this.compact = false, super.key});

  final bool compact;

  static const double _size = 32;
  static const double _stroke = 3;
  static const double _compactSize = 22;
  static const double _compactStroke = 2.5;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SizedBox.square(
        dimension: compact ? _compactSize : _size,
        child: CircularProgressIndicator(
          strokeWidth: compact ? _compactStroke : _stroke,
          strokeAlign: CircularProgressIndicator.strokeAlignInside,
          color: scheme.secondary,
          backgroundColor: scheme.outline,
          semanticsLabel: 'Loading',
        ),
      ),
    );
  }
}
