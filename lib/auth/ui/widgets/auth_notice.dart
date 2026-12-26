import 'package:material_ui/material_ui.dart';

/// A message above an auth form, as wide as its content.
class AuthNotice extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Align(alignment: AlignmentDirectional.centerStart, child: child),
    );
  }
}
