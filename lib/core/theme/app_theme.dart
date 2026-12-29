import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_input_border.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The "Dusk" theme built from `design/tokens.md`. The app is dark only.
abstract final class AppTheme {
  static const _background = Color(0xff12131c);
  static const _surface = Color(0xff1c1e2b);
  static const _surface2 = Color(0xff272a3b);
  static const _line = Color(0xff3b405a);
  static const _text = Color(0xfff4f1ea);
  static const _muted = Color(0xffa3a7bf);
  static const _accent = Color(0xffffae70);
  static const _onAccent = Color(0xff2b1606);
  static const _peer = Color(0xffa5adff);
  static const _error = Color(0xffff8089);
  static const _scrim = Color(0xb307070b);

  /// Opacity of a disabled input; its helper text stays at full strength.
  static const disabledOpacity = 0.55;

  /// The accent of the app's Android notifications, which the system draws.
  static const Color notification = _peer;

  static Color _dimmed(Color color, Set<WidgetState> states) =>
      states.contains(WidgetState.disabled)
      ? color.withValues(alpha: disabledOpacity)
      : color;

  static const _colors = AppColors(
    success: Color(0xff7fd8be),
    disabled: Color(0xff7b809d),
    placeholder: Color(0xff6d7290),
    avatar: Color(0xff2c2e52),
    onAccentMuted: Color(0xff7a4a26),
  );

  static const _scheme = ColorScheme.dark(
    surface: _background,
    surfaceContainer: _surface,
    surfaceContainerHighest: _surface2,
    outline: _line,
    outlineVariant: _line,
    onSurface: _text,
    onSurfaceVariant: _muted,
    primary: _accent,
    onPrimary: _onAccent,
    secondary: _peer,
    onSecondary: _background,
    error: _error,
    onError: _background,
  );

  static ThemeData dark() {
    final text = _textTheme();
    final label = text.labelSmall!;
    final helper = text.bodySmall!;
    // Material shrinks a floating label to 3/4, so this shows as 12/16.
    final floating = label.copyWith(fontSize: 16);

    AppInputBorder outline(Color color) =>
        AppInputBorder(borderSide: BorderSide(color: color, width: 1.5));

    return ThemeData(
      colorScheme: _scheme,
      scaffoldBackgroundColor: _background,
      textTheme: text,
      fontFamily: _body,
      dividerColor: _line,
      appBarTheme: AppBarTheme(
        backgroundColor: _background,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.screen,
        toolbarHeight: AppSizes.toolbar,
        titleTextStyle: text.titleLarge,
        iconTheme: const IconThemeData(color: _text),
        actionsIconTheme: const IconThemeData(color: _muted),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: _surface2,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.menu),
        menuPadding: const EdgeInsets.symmetric(vertical: 8),
        labelTextStyle: WidgetStatePropertyAll(
          text.titleSmall!.copyWith(fontWeight: FontWeight.w600),
        ),
        iconColor: _muted,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: _peer,
        textColor: _background,
        largeSize: 20,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        textStyle: text.labelSmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _surface,
        elevation: 0,
        height: 80,
        indicatorColor: _surface2,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadii.tabIndicator,
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? _accent : _muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => label.copyWith(
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected) ? _text : _muted,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _surface,
        elevation: 0,
        barrierColor: _scrim,
        insetPadding: const EdgeInsets.all(AppSpacing.screen),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.dialog),
        titleTextStyle: text.headlineMedium,
        contentTextStyle: text.bodyMedium!.copyWith(color: _muted),
      ),
      extensions: const [_colors],
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: WidgetStateColor.resolveWith(
          (states) => _dimmed(_surface, states),
        ),
        hoverColor: Colors.transparent,
        // Material adds 4 at each side, for 18 in total.
        contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => floating.copyWith(
            color: states.contains(WidgetState.error)
                ? _error
                : states.contains(WidgetState.focused)
                ? _accent
                : _dimmed(_muted, states),
          ),
        ),
        hintStyle: WidgetStateTextStyle.resolveWith(
          (states) => text.bodyLarge!.copyWith(
            color: _dimmed(_colors.placeholder, states),
          ),
        ),
        helperStyle: helper.copyWith(color: _muted),
        errorStyle: helper.copyWith(color: _error),
        helperMaxLines: 3,
        errorMaxLines: 3,
        border: const AppInputBorder(),
        enabledBorder: const AppInputBorder(),
        disabledBorder: const AppInputBorder(),
        focusedBorder: outline(_accent),
        errorBorder: outline(_error),
        focusedErrorBorder: outline(_error),
      ),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: _accent),
    );
  }

  static const _display = 'Bricolage Grotesque';
  static const _body = 'Figtree';

  static TextStyle _style(
    double size,
    FontWeight weight, {
    String family = _body,
    double? lineHeight,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    height: lineHeight == null ? null : lineHeight / size,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    color: _text,
  );

  /// Chromium, which renders the mockups, sets the display font's optical size
  /// from the font size. Flutter has to be told, or the text comes out
  /// narrower.
  static List<FontVariation> _opticalSize(double size) => [
    FontVariation('opsz', size),
  ];

  static TextTheme _textTheme() => TextTheme(
    // Heading.
    headlineLarge: _style(
      34,
      FontWeight.w700,
      family: _display,
      lineHeight: 38,
    ).copyWith(letterSpacing: -0.6, fontVariations: _opticalSize(34)),
    // Screen title.
    titleLarge: _style(
      28,
      FontWeight.w700,
      family: _display,
      lineHeight: 32,
    ).copyWith(letterSpacing: -0.4, fontVariations: _opticalSize(28)),
    // Empty state title.
    headlineMedium: _style(
      22,
      FontWeight.w700,
      family: _display,
      lineHeight: 28,
    ).copyWith(fontVariations: _opticalSize(22)),
    // Code digit.
    headlineSmall: _style(
      26,
      FontWeight.w600,
      family: _display,
    ).copyWith(fontVariations: _opticalSize(26)),
    // Avatar initials.
    titleMedium: _style(
      16,
      FontWeight.w700,
      family: _display,
    ).copyWith(fontVariations: _opticalSize(16)),
    // Button, then small button.
    labelLarge: _style(16, FontWeight.w700),
    labelMedium: _style(13, FontWeight.w700),
    // Input value.
    bodyLarge: _style(16, FontWeight.w400, lineHeight: 24),
    // Subtitle.
    titleSmall: _style(15, FontWeight.w400, lineHeight: 22),
    bodyMedium: _style(14, FontWeight.w400, lineHeight: 20),
    // Label, then helper.
    labelSmall: _style(12, FontWeight.w500, lineHeight: 16),
    bodySmall: _style(12, FontWeight.w400, lineHeight: 16),
  );
}
