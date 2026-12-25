import 'package:chat_app/app.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('provides the config to the widget tree', (tester) async {
    final config = AppConfig.fromValues(
      supabaseUrl: 'http://10.0.2.2:54321',
      supabaseAnonKey: 'key',
    );

    await tester.pumpWidget(ChatApp(config: config));

    final context = tester.element(find.byType(Scaffold));
    expect(context.read<AppConfig>(), same(config));
  });

  testWidgets('renders dark when the system is set to light', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      ChatApp(
        config: AppConfig.fromValues(
          supabaseUrl: 'http://10.0.2.2:54321',
          supabaseAnonKey: 'key',
        ),
      ),
    );

    final theme = Theme.of(tester.element(find.byType(Scaffold)));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xff12131c));
  });
}
