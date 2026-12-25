import 'package:chat_app/core/widgets/initials_avatar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

void main() {
  test('takes the first letter of the first and last words', () {
    expect(InitialsAvatar.initialsOf('Dana Kim'), 'DK');
    expect(InitialsAvatar.initialsOf('ana maria lopez'), 'AL');
    expect(InitialsAvatar.initialsOf('  Jonas   Weber '), 'JW');
  });

  test('gives one letter for one word and none for no words', () {
    expect(InitialsAvatar.initialsOf('maya'), 'M');
    expect(InitialsAvatar.initialsOf('   '), '');
  });

  test('keeps multi code unit characters whole', () {
    expect(InitialsAvatar.initialsOf('🦊 Émile'), '🦊É');
  });

  testWidgets('sets the initials in the display font', (tester) async {
    await tester.pumpThemed(const InitialsAvatar(name: 'Dana Kim'));

    final style = tester.widget<Text>(find.text('DK')).style!;
    expect(style.fontFamily, 'Bricolage Grotesque');
    expect(style.fontWeight, FontWeight.w700);
    expect(style.fontSize, 16);
  });

  testWidgets('renders the initials in a 48 circle-like box', (tester) async {
    await tester.pumpThemed(const InitialsAvatar(name: 'Dana Kim'));

    expect(find.text('DK'), findsOneWidget);
    expect(find.bySemanticsLabel('Dana Kim'), findsOneWidget);
    expect(tester.getSize(find.byType(InitialsAvatar)).width, 48);
    expect(tester.getSize(find.byType(InitialsAvatar)).height, 48);
  });
}
