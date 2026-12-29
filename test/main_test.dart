import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/main.dart' as app;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/mock_push_repository.dart';

void main() {
  test('refuses to start a build made without a config file', () {
    expect(app.main, throwsA(isA<ConfigException>()));
  });

  test("log out removes this device's push token", () async {
    final client = SupabaseClient(
      'http://localhost:54321',
      'key',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(client.dispose);
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    addTearDown(connectivity.dispose);
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final push = MockPushRepository();
    when(push.unregister).thenAnswer((_) async {});

    final auth = app.createAuthRepository(client, connectivity, database, push);
    await auth.logOut();

    verify(push.unregister).called(1);
  });
}
