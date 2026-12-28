import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Caps a field at [maxRunes] code points, which is how the server counts.
///
/// An edit over the cap keeps the text around it and as much of what was
/// inserted as fits, in whole characters.
class RuneLimitFormatter extends TextInputFormatter {
  const new(this.maxRunes);

  final int maxRunes;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final after = newValue.text;
    if (after.runes.length <= maxRunes) return newValue;
    final before = oldValue.text;
    // What was inserted ends at the cursor, so the text after it was there
    // before.
    final caret = newValue.selection.isValid
        ? newValue.selection.end
        : after.length;
    var suffix = 0;
    while (suffix < after.length - caret &&
        suffix < before.length &&
        after[after.length - 1 - suffix] ==
            before[before.length - 1 - suffix]) {
      suffix++;
    }
    var prefix = 0;
    while (prefix < after.length - suffix &&
        prefix < before.length - suffix &&
        after[prefix] == before[prefix]) {
      prefix++;
    }
    // The first UTF-16 unit of a pair can match while the second differs.
    if (prefix > 0 && after.codeUnitAt(prefix - 1) & 0xfc00 == 0xd800) {
      prefix--;
    }
    final head = after.substring(0, prefix);
    final tail = after.substring(after.length - suffix);
    var room = maxRunes - head.runes.length - tail.runes.length;
    final kept = StringBuffer();
    for (final character
        in after.substring(prefix, after.length - suffix).characters) {
      room -= character.runes.length;
      if (room < 0) break;
      kept.write(character);
    }
    if (kept.isEmpty) return oldValue;
    return TextEditingValue(
      text: '$head$kept$tail',
      selection: TextSelection.collapsed(offset: head.length + kept.length),
    );
  }
}
