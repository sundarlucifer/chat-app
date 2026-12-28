import 'package:chat_app/chat/ui/rune_limit_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = RuneLimitFormatter(5);

  TextEditingValue value(String text, [int? caret]) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: caret ?? text.length),
  );

  String format(TextEditingValue before, TextEditingValue after) =>
      formatter.formatEditUpdate(before, after).text;

  test('accepts text up to the limit', () {
    expect(format(value('abcd'), value('abcde')), 'abcde');
  });

  test('refuses the character past the limit', () {
    expect(format(value('abcde'), value('abcdef')), 'abcde');
    expect(format(value('abcde', 2), value('abXcde', 3)), 'abcde');
  });

  test('cuts a paste to what fits', () {
    expect(format(value('ab'), value('ab123456')), 'ab123');
  });

  test('keeps the text after a paste in the middle', () {
    final result = formatter.formatEditUpdate(
      value('abcd', 2),
      value('ab123cd', 5),
    );

    expect(result.text, 'ab1cd');
    expect(result.selection, const TextSelection.collapsed(offset: 3));
  });

  test('cuts a paste over a selection', () {
    expect(
      format(
        const TextEditingValue(
          text: 'abcde',
          selection: TextSelection(baseOffset: 1, extentOffset: 3),
        ),
        value('a12345de', 6),
      ),
      'a12de',
    );
  });

  test('keeps surrogate pairs whole beside a replaced selection', () {
    // The two emoji share their first UTF-16 unit.
    expect(
      format(
        const TextEditingValue(
          text: 'abc😀',
          selection: TextSelection(baseOffset: 3, extentOffset: 5),
        ),
        value('abc😁😁😁'),
      ),
      'abc😁😁',
    );
  });

  test('counts code points, as the server does', () {
    // One code point each, two UTF-16 units.
    expect(format(value(''), value('😀😀😀😀😀')), '😀😀😀😀😀');
    expect(format(value('😀😀😀😀😀'), value('😀😀😀😀😀😀')), '😀😀😀😀😀');
  });

  test('does not split an emoji made of several code points', () {
    // Three code points: two people and a joiner.
    const pair = '👩\u200d👩';

    expect(format(value('abc'), value('abc$pair')), 'abc');
    expect(format(value('ab'), value('ab$pair')), 'ab$pair');
  });
}
