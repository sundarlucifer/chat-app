import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

void main() {
  testWidgets('shows the offline notice', (tester) async {
    await tester.pumpThemed(
      FailureNotice(kind: AppErrorKind.network, onRetry: () {}),
    );

    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    expect(find.text('No connection'), findsOneWidget);
    expect(
      find.text("You can continue once you're back online."),
      findsOneWidget,
    );
  });

  testWidgets('shows the server error and retries', (tester) async {
    var retries = 0;
    await tester.pumpThemed(
      FailureNotice(kind: AppErrorKind.unexpected, onRetry: () => retries++),
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text("That's on our side. Try again."), findsOneWidget);

    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });
}
