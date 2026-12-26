import 'package:material_ui/material_ui.dart';

/// Placeholder for the signed-in app.
class HomeScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(child: Text('Signed in')),
    );
  }
}
