import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

void main() {
  testWidgets('shows a labelled, centered 32 dp spinner', (tester) async {
    await tester.pumpThemed(const LoadingView());

    final spinner = find.byType(CircularProgressIndicator);
    expect(tester.getSize(spinner), const Size.square(32));
    // Keeps the stroke within the 32 dp box.
    expect(
      tester.widget<CircularProgressIndicator>(spinner).strokeAlign,
      CircularProgressIndicator.strokeAlignInside,
    );
    expect(tester.getCenter(spinner), tester.getCenter(find.byType(Scaffold)));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });
}
