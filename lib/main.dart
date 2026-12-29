import 'package:chat_app/app.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/os_network.dart';
import 'package:chat_app/core/data/supabase_backend.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/push/data/background_push_handler.dart';
import 'package:chat_app/push/data/push_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  // Debug builds keep Flutter's full error dump for development.
  if (!kDebugMode) logUncaughtErrors(const AppLogger());
  // First, so a build without a config fails before touching any plugin.
  final config = AppConfig.fromEnvironment();
  // Plugins used before runApp need the binding.
  WidgetsFlutterBinding.ensureInitialized();
  await startNotifications();
  final supabase = await connectSupabase(config);
  final connectivity = ConnectivityRepository(
    hasNetwork: osHasNetwork(Connectivity()),
  );
  final database = AppDatabase.open();
  final push = PushRepository.firebase(supabase, connectivity);
  runApp(
    ChatApp(
      config: config,
      database: database,
      connectivity: connectivity,
      auth: createAuthRepository(supabase, connectivity, database, push),
      friends: FriendsRepository(supabase, connectivity, database),
      messages: MessagesRepository(supabase, connectivity, database),
      push: push,
      notifications: createNotificationRepository(),
    ),
  );
}

/// The app's [AuthRepository], whose log out also stops pushes to this device.
@visibleForTesting
AuthRepository createAuthRepository(
  SupabaseClient supabase,
  ConnectivityRepository connectivity,
  AppDatabase database,
  PushRepository push,
) => AuthRepository(
  supabase,
  connectivity,
  database,
  beforeSignOut: [push.unregister],
);
