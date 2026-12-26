import 'package:chat_app/app.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/mock_auth_repository.dart';

void main() {
  final config = AppConfig.fromValues(
    supabaseUrl: 'http://10.0.2.2:54321',
    supabaseAnonKey: 'key',
  );
  late AppDatabase database;
  late ConnectivityRepository connectivity;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    connectivity = ConnectivityRepository(hasNetwork: const Stream.empty());
  });

  tearDown(() async {
    await connectivity.dispose();
    await database.close();
  });

  final auth = MockAuthRepository();

  Widget app() => ChatApp(
    config: config,
    database: database,
    connectivity: connectivity,
    auth: auth,
  );

  testWidgets('provides the app-wide objects to the tree', (tester) async {
    await tester.pumpWidget(app());

    final context = tester.element(find.byType(Scaffold));
    expect(context.read<AppConfig>(), same(config));
    expect(context.read<AppDatabase>(), same(database));
    expect(context.read<AuthRepository>(), same(auth));
    expect(context.read<ConnectivityRepository>(), same(connectivity));
    expect(context.read<ConnectivityCubit>().state, ConnectivityStatus.online);
  });

  testWidgets('renders dark when the system is set to light', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(app());

    final theme = Theme.of(tester.element(find.byType(Scaffold)));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xff12131c));
  });
}
