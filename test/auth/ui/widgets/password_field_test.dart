import 'package:chat_app/auth/ui/widgets/password_field.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_themed.dart';

void main() {
  late TextEditingController password;

  setUp(() => password = TextEditingController());
  tearDown(() => password.dispose());

  testWidgets('next moves to the following field, past the eye', (
    tester,
  ) async {
    await tester.pumpThemed(
      Column(
        children: [
          PasswordField(
            controller: password,
            textInputAction: TextInputAction.next,
          ),
          const AppTextField(label: 'Display name'),
        ],
      ),
    );
    await tester.showKeyboard(find.byType(TextField).first);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();

    final next = tester.widget<EditableText>(find.byType(EditableText).last);
    expect(next.focusNode.hasFocus, isTrue);
  });

  testWidgets('offers no suggestions while the password is shown', (
    tester,
  ) async {
    await tester.pumpThemed(PasswordField(controller: password));

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isFalse);
    expect(field.enableSuggestions, isFalse);
  });
}
