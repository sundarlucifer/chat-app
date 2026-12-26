import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of the auth screens: a top bar, a heading, the form, and a footer
/// held at the bottom. Scrolls when there isn't room.
class AuthScaffold extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.children,
    this.step,
    this.footer,
    this.highlight,
    this.onBack,
    super.key,
  });

  static const double _barHeight = 56;
  static const double _barInset = AppSpacing.screen / 2;

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Such as "Step 1 of 3".
  final String? step;
  final Widget? footer;

  /// Ends the subtitle on its own line, emphasized: an email address.
  final String? highlight;

  /// Puts a back button in the top bar, in place of the logo.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final stepText = step;
    final subtitleStyle = theme.textTheme.titleSmall!;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              // Half here: the back button sits closer to the edge than the
              // rest of the screen.
              padding: const EdgeInsets.symmetric(horizontal: _barInset),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: _barHeight,
                      child: Row(
                        children: [
                          if (onBack != null)
                            _BackButton(onPressed: onBack!)
                          else
                            const Padding(
                              padding: EdgeInsets.only(left: _barInset),
                              child: AppLogo(),
                            ),
                          if (stepText != null)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: _barInset,
                                ),
                                child: Text(
                                  stepText,
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.labelMedium!.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screen - _barInset,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 12),
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: theme.textTheme.headlineLarge,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subtitle,
                              style: subtitleStyle.copyWith(color: muted),
                            ),
                            if (highlight != null)
                              Text(
                                highlight!,
                                style: subtitleStyle.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            const SizedBox(height: 24),
                            ...children,
                            if (footer != null) ...[
                              const Spacer(),
                              const SizedBox(height: 16),
                              footer!,
                            ] else
                              // Inside the fill: a sliver's trailing padding
                              // would add to the screen's height and make it
                              // scroll.
                              const SizedBox(height: AppSpacing.screen),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: 'Back',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainer,
        foregroundColor: scheme.onSurface,
        fixedSize: const Size.square(40),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
      ),
      icon: const Icon(Icons.arrow_back, size: 20),
    );
  }
}
