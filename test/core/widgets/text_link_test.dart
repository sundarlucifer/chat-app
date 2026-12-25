import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_themed.dart';

void main() {
  final theme = AppTheme.dark();

  TextStyle styleOf(WidgetTester tester) =>
      tester.renderObject<RenderParagraph>(find.text('Resend')).text.style!;

  testWidgets('is accent and bold when enabled', (tester) async {
    await tester.pumpThemed(TextLink(label: 'Resend', onPressed: () {}));

    expect(styleOf(tester).color, theme.colorScheme.primary);
    expect(styleOf(tester).fontWeight, FontWeight.w700);
  });

  testWidgets('uses the disabled color and a lighter weight', (tester) async {
    await tester.pumpThemed(const TextLink(label: 'Resend', onPressed: null));

    expect(styleOf(tester).color, theme.extension<AppColors>()!.disabled);
    expect(styleOf(tester).fontWeight, FontWeight.w600);
  });
}
