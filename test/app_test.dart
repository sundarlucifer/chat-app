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
}
