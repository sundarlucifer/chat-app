import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/router/app_router.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  Future<void> pumpHome(WidgetTester tester) async {
    final auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    final router = createRouter(auth: auth, initialLocation: AppRoutes.home);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<AuthRepository>.value(
        value: auth,
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
  }

  Finder title(String text) => find.widgetWithText(AppBar, text);

  testWidgets('switches between the Chats and Friends tabs', (tester) async {
    await pumpHome(tester);
    expect(title('Chats'), findsOneWidget);

    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();

    expect(title('Friends'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing);
  });

  testWidgets('opens Settings from Chats and comes back', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(title('Settings'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(title('Chats'), findsOneWidget);
  });
}
