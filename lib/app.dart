import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ChatApp extends StatelessWidget {
  const new({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: config,
      // Dark only (Q35): with no darkTheme, the system setting has no effect.
      child: MaterialApp(
        title: 'chat-app',
        theme: AppTheme.dark(),
        home: const Scaffold(body: Center(child: Text('chat-app'))),
      ),
    );
  }
}
