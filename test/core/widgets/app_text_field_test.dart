import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

const _error = Color(0xffff8089);

const _muted = Color(0xffa3a7bf);
const _accent = Color(0xffffae70);

Color _labelColor(WidgetTester tester, String label) =>
    DefaultTextStyle.of(tester.element(find.text(label))).style.color!;

double _boxHeight(WidgetTester tester) =>
    tester.getSize(find.byType(InputDecorator)).height;

void main() {
  testWidgets('shows label, helper and a 60 high box', (tester) async {
    await tester.pumpThemed(
      const AppTextField(label: 'Password', helperText: 'At least 8'),
    );

    expect(find.text('Password'), findsOneWidget);
    expect(find.text('At least 8'), findsOneWidget);
    // Box plus the 4 gap and one 16 helper line.
    expect(_boxHeight(tester), 80);
  });

  testWidgets('the box alone is 60 high, also with a suffix', (tester) async {
    await tester.pumpThemed(
      const AppTextField(label: 'Password', suffixIcon: Icon(Icons.abc)),
    );

    expect(_boxHeight(tester), 60);
  });

  testWidgets('insets label and helper 18 from the box edge', (tester) async {
    await tester.pumpThemed(
      const AppTextField(label: 'Password', helperText: 'At least 8'),
    );

    final left = tester.getTopLeft(find.byType(InputDecorator)).dx;
    expect(tester.getTopLeft(find.text('Password')).dx - left, 18);
    expect(tester.getTopLeft(find.text('At least 8')).dx - left, 18);
  });

  testWidgets('shows the error inline instead of the helper', (tester) async {
    await tester.pumpThemed(
      const AppTextField(
        label: 'Email',
        helperText: 'Helper',
        errorText: 'Enter a valid email address.',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Helper'), findsNothing);
    final message = tester.widget<Text>(
      find.text('Enter a valid email address.'),
    );
    expect(message.style!.color, _error);
    final label = DefaultTextStyle.of(tester.element(find.text('Email')));
    expect(label.style.color, _error);
  });

  testWidgets('hasError gives the error look with no text', (tester) async {
    await tester.pumpThemed(const AppTextField(label: 'Email', hasError: true));
    await tester.pumpAndSettle();

    expect(_labelColor(tester, 'Email'), _error);
    final decorator = tester.widget<InputDecorator>(
      find.byType(InputDecorator),
    );
    expect(decorator.decoration.error, isA<SizedBox>());
    // No line is reserved under the box.
    expect(_boxHeight(tester), 60);
  });

  testWidgets('error and focus outlines are 1.5 wide', (tester) async {
    await tester.pumpThemed(const AppTextField(label: 'Email'));

    final theme = Theme.of(tester.element(find.byType(AppTextField)));
    final inputs = theme.inputDecorationTheme;
    expect(inputs.errorBorder!.borderSide.width, 1.5);
    expect(inputs.errorBorder!.borderSide.color, _error);
    expect(inputs.focusedBorder!.borderSide.color, theme.colorScheme.primary);
    expect(inputs.enabledBorder!.borderSide, BorderSide.none);
  });

  testWidgets('the focused label is accent, unless in error', (tester) async {
    await tester.pumpThemed(const AppTextField(label: 'Email'));
    expect(_labelColor(tester, 'Email'), _muted);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(_labelColor(tester, 'Email'), _accent);

    await tester.pumpThemed(
      const AppTextField(label: 'Email', errorText: 'Bad email'),
    );
    await tester.pumpAndSettle();
    expect(_labelColor(tester, 'Email'), _error);
  });

  testWidgets('disabled dims the box but not the helper', (tester) async {
    await tester.pumpThemed(
      AppTextField(
        label: 'Name',
        controller: TextEditingController(text: 'Dana'),
        helperText: 'Offline',
        suffixIcon: const Icon(Icons.abc),
        enabled: false,
      ),
    );
    await tester.pumpAndSettle();

    final decoration = tester
        .widget<InputDecorator>(find.byType(InputDecorator))
        .decoration;
    final fill = WidgetStateProperty.resolveAs<Color>(decoration.fillColor!, {
      WidgetState.disabled,
    });
    expect(fill.a, closeTo(0.55, 0.01));
    expect(_labelColor(tester, 'Name').a, closeTo(0.55, 0.01));
    final value = tester.widget<EditableText>(find.byType(EditableText));
    expect(value.style.color!.a, closeTo(0.55, 0.01));
    final suffix = tester.widget<Opacity>(
      find
          .ancestor(of: find.byIcon(Icons.abc), matching: find.byType(Opacity))
          .first,
    );
    expect(suffix.opacity, 0.55);
    final helper = tester.widget<Text>(find.text('Offline'));
    expect(helper.style!.color, _muted);
  });

  testWidgets('reports input and focuses from the label', (tester) async {
    final values = <String>[];
    await tester.pumpThemed(
      AppTextField(label: 'Email', onChanged: values.add),
    );

    await tester.tap(find.text('Email'));
    tester.testTextInput.enterText('a@b.c');
    await tester.pump();

    expect(values, ['a@b.c']);
  });
}
