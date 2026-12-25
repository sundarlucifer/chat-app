import 'package:chat_app/core/widgets/empty_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

void main() {
  testWidgets('shows the illustration, title and message', (tester) async {
    await tester.pumpThemed(
      const EmptyView(
        illustration: Icon(Icons.forum),
        title: 'No chats yet',
        message: 'Pick someone in Friends and say hi.',
      ),
    );

    expect(find.byIcon(Icons.forum), findsOneWidget);
    expect(find.text('No chats yet'), findsOneWidget);
    expect(find.text('Pick someone in Friends and say hi.'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('spaces the illustration, title and message', (tester) async {
    await tester.pumpThemed(
      const EmptyView(
        illustration: Icon(Icons.forum),
        title: 'No chats yet',
        message: 'Say hi.',
      ),
    );

    final illustration = tester.getRect(find.byIcon(Icons.forum));
    final title = tester.getRect(find.text('No chats yet'));
    final message = tester.getRect(find.text('Say hi.'));
    expect(title.top - illustration.bottom, 20);
    expect(message.top - title.bottom, 8);
  });

  testWidgets('calls the action', (tester) async {
    var taps = 0;
    await tester.pumpThemed(
      EmptyView(
        title: 'No chats yet',
        message: 'Say hi.',
        actionLabel: 'Go to Friends',
        onAction: () => taps++,
      ),
    );

    await tester.tap(find.text('Go to Friends'));

    expect(taps, 1);
  });

  testWidgets('scrolls instead of overflowing with large text', (tester) async {
    tester.view.physicalSize = const Size(360, 300);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpThemed(
      const EmptyView(
        title: 'No chats yet',
        message: 'Pick someone in Friends and say hi.',
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
