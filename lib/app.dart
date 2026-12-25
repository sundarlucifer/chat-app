import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ChatApp extends StatelessWidget {
  const new({
    required this.config,
    required this.database,
    required this.connectivity,
    super.key,
  });

  final AppConfig config;
  final AppDatabase database;
  final ConnectivityRepository connectivity;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: config),
        RepositoryProvider.value(value: database),
        RepositoryProvider.value(value: connectivity),
      ],
      child: BlocProvider(
        create: (_) => ConnectivityCubit(connectivity),
        // Dark only (Q35): with no darkTheme, the system setting has no effect.
        child: MaterialApp(
          title: 'chat-app',
          theme: AppTheme.dark(),
          home: const Scaffold(body: Center(child: Text('chat-app'))),
        ),
      ),
    );
  }
}
