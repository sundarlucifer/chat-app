import 'package:material_ui/material_ui.dart';

/// Placeholder for step 2 of signup (S-9).
class VerifyEmailScreen extends StatelessWidget {
  const new({required this.email, super.key});

  /// Where the code was sent.
  final String email;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Verify email')),
    );
  }
}
