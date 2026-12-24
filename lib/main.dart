import 'package:chat_app/app.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/os_network.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Debug builds keep Flutter's full error dump for development.
  if (!kDebugMode) logUncaughtErrors(const AppLogger());
  // First, so a build without a config fails before touching any plugin.
  final config = AppConfig.fromEnvironment();
  // The connectivity plugin needs the binding before runApp.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChatApp(
      config: config,
      database: AppDatabase.open(),
      connectivity: ConnectivityRepository(
        hasNetwork: osHasNetwork(Connectivity()),
      ),
    ),
  );
}
