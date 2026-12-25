import 'package:material_ui/material_ui.dart';

/// The first load of a screen with an empty cache (Q68). Cached data is never
/// replaced by this.
class LoadingView extends StatelessWidget {
  const new({super.key});

  static const double _size = 32;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SizedBox.square(
        dimension: _size,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          strokeAlign: CircularProgressIndicator.strokeAlignInside,
          color: scheme.secondary,
          backgroundColor: scheme.outline,
          semanticsLabel: 'Loading',
        ),
      ),
    );
  }
}
