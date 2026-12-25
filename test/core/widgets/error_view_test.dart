import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/error_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

void main() {
  testWidgets('calls the retry callback', (tester) async {
    var retries = 0;
    await tester.pumpThemed(
      ErrorView(kind: AppErrorKind.unexpected, onRetry: () => retries++),
    );

    await tester.tap(find.text('Try again'));

    expect(retries, 1);
  });

  testWidgets('shows the generic message', (tester) async {
    await tester.pumpThemed(
      ErrorView(kind: AppErrorKind.unexpected, onRetry: () {}),
    );

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text("That's on our side."), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('shows the offline message', (tester) async {
    await tester.pumpThemed(
      ErrorView(kind: AppErrorKind.network, onRetry: () {}),
    );

    expect(find.text('No connection'), findsOneWidget);
    expect(
      find.text("You can continue once you're back online."),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
  });

  testWidgets('gives Try again a 48 dp tap target', (tester) async {
    await tester.pumpThemed(
      ErrorView(kind: AppErrorKind.network, onRetry: () {}),
    );

    final size = tester.getSize(find.byType(TextButton));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });

  testWidgets('does not overflow with large text', (tester) async {
    tester.view.physicalSize = const Size(360, 300);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpThemed(
      ErrorView(kind: AppErrorKind.network, onRetry: () {}),
    );

    expect(tester.takeException(), isNull);
  });
}
