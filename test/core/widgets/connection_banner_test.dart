import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/connection_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockSyncCubit extends Mock implements SyncCubit;

void main() {
  Future<void> pumpBanner(WidgetTester tester, SyncStatus status) async {
    final sync = _MockSyncCubit();
    when(() => sync.state).thenReturn(status);
    when(() => sync.stream).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: BlocProvider<SyncCubit>.value(
          value: sync,
          child: const Scaffold(body: ConnectionBanner()),
        ),
      ),
    );
  }

  testWidgets('takes no space while online', (tester) async {
    await pumpBanner(tester, SyncStatus.online);

    expect(tester.getSize(find.byType(ConnectionBanner)).height, 0);
  });

  testWidgets('says when there is no connection', (tester) async {
    await pumpBanner(tester, SyncStatus.offline);

    expect(find.text('No connection'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('spins while reconnecting', (tester) async {
    await pumpBanner(tester, SyncStatus.reconnecting);

    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
