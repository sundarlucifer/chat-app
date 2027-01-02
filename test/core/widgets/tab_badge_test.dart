import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/tab_badge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    int count, {
    int maxCount = 999,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      theme: AppTheme.dark(),
      home: Scaffold(
        bottomNavigationBar: NavigationBar(
          destinations: [
            NavigationDestination(
              icon: TabBadge(
                count: count,
                maxCount: maxCount,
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

  testWidgets('leaves the icon recognisable at large text', (tester) async {
    // The Chats cap and the Friends cap, and a count below both.
    for (final (count, maxCount) in [(42, 999), (100, 99), (1000, 999)]) {
      // From the icon, which moves up as the tab's label grows.
      Future<Rect> badgeAt(double textScale) async {
        await pump(tester, count, maxCount: maxCount, textScale: textScale);
        await tester.pumpAndSettle();
        final icon = find.byIcon(Icons.chat_bubble_outline);
        return tester
            .getRect(find.byType(Badge))
            .shift(-tester.getTopLeft(icon));
      }

      final normal = await badgeAt(1);
      final large = await badgeAt(2);

      // No taller, so as much of the 24 icon shows below it as at scale 1.
      expect(large.bottom, normal.bottom);
      expect(large.bottom, lessThan(16));
      // The number still grows, up to the scale of the tab labels.
      expect(large.width, greaterThan(normal.width));
      expect(large, await badgeAt(1.3));
    }
  });

  testWidgets('shows no badge at zero', (tester) async {
    await pump(tester, 0);

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
    expect(find.text('0'), findsNothing);
  });
}
