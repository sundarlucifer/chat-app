import 'package:chat_app/core/config/app_config.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ChatApp extends StatelessWidget {
  const new({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: config,
      child: const MaterialApp(
        title: 'chat-app',
        home: Scaffold(body: Center(child: Text('chat-app'))),
      ),
    );
  }
}
