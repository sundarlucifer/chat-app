import 'package:chat_app/core/widgets/app_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

Material _fill(WidgetTester tester) => tester.widget<Material>(
  find.descendant(
    of: find.byType(FilledButton),
    matching: find.byType(Material),
  ),
);

void main() {
  const accent = Color(0xffffae70);
  const surface2 = Color(0xff272a3b);

  testWidgets('primary is accent filled and takes taps', (tester) async {
    var taps = 0;
    await tester.pumpThemed(
      AppButton.primary(label: 'Log in', onPressed: () => taps++),
    );

    await tester.tap(find.text('Log in'));

    expect(taps, 1);
    expect(_fill(tester).color, accent);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.getSize(find.byType(FilledButton)).height, 56);
  });

  testWidgets('secondary is a surface-2 pill', (tester) async {
    await tester.pumpThemed(
      AppButton.secondary(label: 'Decline', onPressed: () {}),
    );

    expect(_fill(tester).color, surface2);
    expect(_fill(tester).shape, isA<StadiumBorder>());
  });

  testWidgets('disabled is surface-2', (tester) async {
    await tester.pumpThemed(
      const AppButton.primary(label: 'Log in', onPressed: null),
    );

    expect(_fill(tester).color, surface2);
  });

  testWidgets('in progress shows a spinner and ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpThemed(
      AppButton.primary(
        label: 'Log in',
        onPressed: () => taps++,
        inProgress: true,
      ),
    );

    await tester.tap(find.byType(FilledButton));

    expect(taps, 0);
    final label = tester.widget<Visibility>(
      find.ancestor(of: find.text('Log in'), matching: find.byType(Visibility)),
    );
    expect(label.visible, isFalse);
    expect(find.bySemanticsLabel('Log in'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_fill(tester).color, accent);
  });

  testWidgets('secondary in progress keeps its fill', (tester) async {
    await tester.pumpThemed(
      AppButton.secondary(label: 'Decline', onPressed: () {}, inProgress: true),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_fill(tester).color, surface2);
  });

  testWidgets('keeps its width while in progress', (tester) async {
    Future<double> widthWith({required bool inProgress}) async {
      await tester.pumpThemed(
        Row(
          children: [
            AppButton.secondary(
              label: 'Cancel request',
              onPressed: () {},
              small: true,
              inProgress: inProgress,
            ),
          ],
        ),
      );
      return tester.getSize(find.byType(FilledButton)).width;
    }

    final idle = await widthWith(inProgress: false);

    expect(idle, greaterThan(96));
    expect(await widthWith(inProgress: true), idle);
  });

  testWidgets('small is 36 high with a 48 tap target', (tester) async {
    await tester.pumpThemed(
      Row(
        children: [
          AppButton.primary(label: 'Add', onPressed: () {}, small: true),
        ],
      ),
    );

    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      ),
      const Size(96, 36),
    );
    expect(tester.getSize(find.byType(FilledButton)).height, 48);
  });
}
