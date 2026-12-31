import 'dart:async';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/splash_screen.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_auth_repository.dart';

void main() {
  // The session check never finishes, so the splash stays up.
  Future<void> pumpScreen(WidgetTester tester) async {
    final auth = MockAuthRepository();
    when(() => auth.signedInEmail).thenReturn('maya@example.com');
    when(auth.hasProfile).thenAnswer((_) => Completer<bool>().future);
    await tester.pumpWidget(
      RepositoryProvider<AuthRepository>.value(
        value: auth,
        child: MaterialApp(theme: AppTheme.dark(), home: const SplashScreen()),
      ),
    );
  }

  testWidgets('draws the logo at the mockup size', (tester) async {
    await pumpScreen(tester);

    expect(tester.getSize(find.byType(AppLogo)), const Size.square(112));
  });

  testWidgets('draws the wordmark tighter than a screen title', (tester) async {
    await pumpScreen(tester);

    final wordmark = tester.widget<Text>(find.text('Dusk Chat'));
    expect(wordmark.style!.fontSize, 28);
    expect(wordmark.style!.letterSpacing, -0.5);
  });
}
