import 'dart:async';

import 'package:chat_app/app.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/config/app_config.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/mock_auth_repository.dart';
import 'helpers/mock_friends_repository.dart';
import 'helpers/mock_messages_repository.dart';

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

  late MockAuthRepository auth;
  final friends = MockFriendsRepository();
  final messages = MockMessagesRepository();
  late StreamController<void> expired;
  String? email;

  setUp(() {
    email = null;
    expired = StreamController<void>.broadcast();
    auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenAnswer((_) => email);
    when(() => auth.sessionExpired).thenAnswer((_) => expired.stream);
    when(auth.hasProfile).thenAnswer((_) async => true);
  });

  tearDown(() => expired.close());

  Widget app() => ChatApp(
    config: config,
    database: database,
    connectivity: connectivity,
    auth: auth,
    friends: friends,
    messages: messages,
  );

  testWidgets('provides the app-wide objects to the tree', (tester) async {
    await tester.pumpWidget(app());

    final context = tester.element(find.byType(Scaffold).first);
    expect(context.read<AppConfig>(), same(config));
    expect(context.read<AppDatabase>(), same(database));
    expect(context.read<FriendsRepository>(), same(friends));
    expect(context.read<MessagesRepository>(), same(messages));
    expect(context.read<AuthRepository>(), same(auth));
    expect(context.read<ConnectivityRepository>(), same(connectivity));
    expect(context.read<ConnectivityCubit>().state, ConnectivityStatus.online);
  });

  testWidgets('renders dark when the system is set to light', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(app());

    final theme = Theme.of(tester.element(find.byType(Scaffold).first));
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xff12131c));
  });

  testWidgets('starts on the splash, then opens Login', (tester) async {
    await tester.pumpWidget(app());
    expect(find.text('chat-app'), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('a session of a finished account opens Chats', (tester) async {
    email = 'maya@example.com';

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('a session without a profile opens Account details', (
    tester,
  ) async {
    email = 'maya@example.com';
    when(auth.hasProfile).thenAnswer((_) async => false);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Almost there'), findsOneWidget);
  });

  testWidgets('a rejected refresh routes to Login', (tester) async {
    email = 'maya@example.com';
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    email = null;
    expired.add(null);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
