import 'dart:io';

import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The `| name | `#hex` |` rows of the color table in tokens.md.
Map<String, Color> _documentedColors() {
  final row = RegExp(r'^\| ([a-z0-9-]+) \| `#([0-9a-f]{6})` \|');
  return {
    for (final line in File('design/tokens.md').readAsLinesSync())
      if (row.firstMatch(line) case final match?)
        match[1]!: Color(int.parse('ff${match[2]}', radix: 16)),
  };
}

void main() {
  final theme = AppTheme.dark();

  test('every color in tokens.md is in the theme', () {
    final scheme = theme.colorScheme;
    final extra = theme.extension<AppColors>()!;

    expect({
      'background': theme.scaffoldBackgroundColor,
      'surface': scheme.surfaceContainer,
      'surface-2': scheme.surfaceContainerHighest,
      'line': scheme.outline,
      'text': scheme.onSurface,
      'muted': scheme.onSurfaceVariant,
      'accent': scheme.primary,
      'on-accent': scheme.onPrimary,
      'peer': scheme.secondary,
      'error': scheme.error,
      'success': extra.success,
      'disabled': extra.disabled,
      'placeholder': extra.placeholder,
      'avatar': extra.avatar,
      'on-accent-muted': extra.onAccentMuted,
    }, _documentedColors());
  });

  test('text styles match the typography table', () {
    final text = theme.textTheme;
    void expectStyle(
      TextStyle? style,
      String family,
      FontWeight weight,
      double size, [
      double? lineHeight,
    ]) {
      expect(style!.fontFamily, family);
      expect(style.fontWeight, weight);
      expect(style.fontSize, size);
      if (lineHeight != null) {
        expect(style.height! * size, closeTo(lineHeight, 0.001));
      }
    }

    const display = 'Bricolage Grotesque';
    const body = 'Figtree';
    expectStyle(text.headlineLarge, display, FontWeight.w700, 34, 38);
    expect(text.headlineLarge!.letterSpacing, -0.6);
    expectStyle(text.titleLarge, display, FontWeight.w700, 28, 32);
    expect(text.titleLarge!.letterSpacing, -0.4);
    expectStyle(text.headlineMedium, display, FontWeight.w700, 22, 28);
    expect(text.headlineMedium!.fontVariations, const [
      FontVariation('opsz', 22),
    ]);
    expectStyle(text.headlineSmall, display, FontWeight.w600, 26);
    expectStyle(text.titleMedium, display, FontWeight.w700, 16);
    expectStyle(text.labelLarge, body, FontWeight.w700, 16);
    expectStyle(text.labelMedium, body, FontWeight.w700, 13);
    expectStyle(text.bodyLarge, body, FontWeight.w400, 16, 24);
    expectStyle(text.titleSmall, body, FontWeight.w400, 15, 22);
    expectStyle(text.bodyMedium, body, FontWeight.w400, 14, 20);
    expectStyle(text.labelSmall, body, FontWeight.w500, 12, 16);
    expectStyle(text.bodySmall, body, FontWeight.w400, 12, 16);
  });

  test('dialogs dim what is behind them as designed', () {
    expect(theme.dialogTheme.barrierColor, const Color(0xb307070b));
  });

  test('spacing matches tokens.md', () {
    expect(AppSpacing.screen, 24);
    expect(AppSpacing.fieldGap, 12);
    expect(AppSpacing.buttonTop, 24);
  });

  testWidgets('both font families are bundled', (tester) async {
    final manifest = await rootBundle.loadString('FontManifest.json');

    expect(manifest, contains('"family":"Figtree"'));
    expect(manifest, contains('"family":"Bricolage Grotesque"'));
  });

  test('interpolates between themes without losing the custom parts', () {
    final other = theme.copyWith(
      extensions: [
        theme.extension<AppColors>()!.copyWith(success: Colors.black),
      ],
    );
    final half = ThemeData.lerp(theme, other, 0.5);

    expect(half.extension<AppColors>()!.success, isNot(Colors.black));
    expect(half.extension<AppColors>()!.avatar, const Color(0xff2c2e52));

    final inputs = theme.inputDecorationTheme;
    final border =
        ShapeBorder.lerp(inputs.enabledBorder, inputs.focusedBorder, 0.5)!
            as InputBorder;
    expect(border.isOutline, isFalse);
    expect(border.borderSide.width, closeTo(0.75, 0.001));
  });
}
