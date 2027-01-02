import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/tab_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, int count) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(
        bottomNavigationBar: NavigationBar(
          destinations: [
            NavigationDestination(
              icon: TabBadge(
                count: count,
                child: const Icon(Icons.chat_bubble_outline),
              ),
              label: 'Chats',
            ),
            const NavigationDestination(icon: Icon(Icons.tune), label: 'Other'),
          ],
        ),
      ),
    ),
  );

  testWidgets('sits where the design puts it, however wide', (tester) async {
    for (final count in [2, 1000]) {
      await pump(tester, count);
      await tester.pumpAndSettle();

      final indicator = tester.getRect(find.byType(NavigationIndicator).first);
      final badge = tester.getRect(find.byType(Badge));
      expect(badge.right, indicator.right - 10);
      expect(badge.top, indicator.top - 2);
    }
    expect(find.text('999+'), findsOneWidget);
  });

  testWidgets('shows no badge at zero', (tester) async {
    await pump(tester, 0);

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    expect(find.text('0'), findsNothing);
  });
}
