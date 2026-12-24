import 'package:chat_app/app.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(ChatApp(config: AppConfig.fromEnvironment()));
}
