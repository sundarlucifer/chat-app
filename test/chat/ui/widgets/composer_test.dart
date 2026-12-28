import 'dart:async';

import 'package:chat_app/chat/ui/widgets/composer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_themed.dart';

void main() {
  late List<String> sent;

  Future<void> pumpComposer(
    WidgetTester tester, {
    Future<bool> Function(String)? onSend,
  }) {
    sent = [];
    return tester.pumpThemed(
      Composer(
        onSend:
            onSend ??
            (text) async {
              sent.add(text);
              return true;
            },
      ),
    );
  }

  Finder button() => find.widgetWithIcon(IconButton, Icons.arrow_upward);
  bool enabled(WidgetTester tester) =>
      tester.widget<IconButton>(button()).onPressed != null;
  String text(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).controller.text;

  Future<void> enter(WidgetTester tester, String value) async {
    await tester.enterText(find.byType(TextField), value);
    await tester.pump();
  }

  testWidgets('disables send for blank text', (tester) async {
    await pumpComposer(tester);
    expect(find.text('Message'), findsOneWidget);
    expect(enabled(tester), isFalse);

    await enter(tester, ' \n\t ');
    expect(enabled(tester), isFalse);

    await enter(tester, ' a ');
    expect(enabled(tester), isTrue);
  });

  testWidgets('sends trimmed text and empties the field', (tester) async {
    await pumpComposer(tester);
    await enter(tester, '  hi 👋\n\nthere \n');

    await tester.tap(button());
    await tester.pump();

    expect(sent, ['hi 👋\n\nthere']);
    expect(text(tester), isEmpty);
    expect(enabled(tester), isFalse);
  });

  testWidgets('puts the draft back when it could not be queued', (
    tester,
  ) async {
    final queued = Completer<bool>();
    await pumpComposer(tester, onSend: (_) => queued.future);
    await enter(tester, '  hi \n');

    await tester.tap(button());
    await tester.pump();
    expect(text(tester), isEmpty);

    queued.complete(false);
    await tester.pump();

    expect(text(tester), '  hi \n');
    expect(enabled(tester), isTrue);
  });

  testWidgets('keeps newer text over a draft that was not queued', (
    tester,
  ) async {
    final queued = Completer<bool>();
    await pumpComposer(tester, onSend: (_) => queued.future);
    await enter(tester, 'first');
    await tester.tap(button());
    await tester.pump();
    await enter(tester, 'second');

    queued.complete(false);
    await tester.pump();

    expect(text(tester), 'second');
  });

  testWidgets('makes Enter a newline and never a send', (tester) async {
    await pumpComposer(tester);
    final field = tester.widget<TextField>(find.byType(TextField));

    expect(field.keyboardType, TextInputType.multiline);
    expect(field.textInputAction, TextInputAction.newline);

    await enter(tester, 'a');
    await tester.testTextInput.receiveAction(TextInputAction.newline);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sent, isEmpty);
  });

  testWidgets('grows to six lines and then scrolls', (tester) async {
    await pumpComposer(tester);
    double height() => tester.getSize(find.byType(TextField)).height;
    expect(height(), 48);

    await enter(tester, List.filled(6, 'a').join('\n'));
    expect(height(), 6 * 24 + 24);

    await enter(tester, List.filled(20, 'a').join('\n'));
    expect(height(), 6 * 24 + 24);
  });

  testWidgets('counts from 3,800', (tester) async {
    await pumpComposer(tester);

    await enter(tester, 'a' * 3799);
    expect(find.textContaining('/ 4,000'), findsNothing);

    await enter(tester, 'a' * 3800);
    expect(find.text('3,800 / 4,000'), findsOneWidget);

    await enter(tester, '😀' * 4000);
    expect(find.text('4,000 / 4,000'), findsOneWidget);
  });

  testWidgets('takes no 4,001st character, typed or pasted', (tester) async {
    await pumpComposer(tester);
    await enter(tester, 'a' * 4000);
    await enter(tester, 'a' * 4001);
    expect(text(tester).length, 4000);

    await enter(tester, '');
    await enter(tester, 'b' * 5000);
    expect(text(tester), 'b' * 4000);
  });

  testWidgets('is styled as designed', (tester) async {
    await pumpComposer(tester);

    expect(tester.getSize(button()), const Size(48, 48));
    expect(find.byTooltip('Send'), findsOneWidget);
    final style = tester.widget<IconButton>(button()).style!;
    Color? fill(Set<WidgetState> states) =>
        style.backgroundColor!.resolve(states);
    expect(fill({}), const Color(0xffffae70));
    expect(fill({WidgetState.disabled}), const Color(0xff272a3b));
    final field = tester.getRect(find.byType(TextField));
    expect(tester.getRect(button()).left - field.right, 8);
    expect(tester.getRect(button()).bottom, field.bottom);
    expect(tester.getTopLeft(find.byType(EditableText)).dx - field.left, 18);

    await enter(tester, 'a' * 3800);
    // The counter's 24 line and 12 under it; the gap is inside the field.
    expect(
      tester.getRect(button()).bottom -
          tester.getRect(find.byType(TextField)).bottom,
      24 + 12,
    );
  });
}
