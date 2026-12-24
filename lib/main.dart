import 'package:chat_app/app.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Debug builds keep Flutter's full error dump for development.
  if (!kDebugMode) logUncaughtErrors(const AppLogger());
  runApp(ChatApp(config: AppConfig.fromEnvironment()));
}
