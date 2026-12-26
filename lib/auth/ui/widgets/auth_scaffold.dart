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
    super.key,
  });

  static const double _barHeight = 56;

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Such as "Step 1 of 3".
  final String? step;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final stepText = step;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
              ),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: _barHeight,
                      child: Row(
                        children: [
                          const AppLogo(),
                          if (stepText != null)
                            Expanded(
                              child: Text(
                                stepText,
                                textAlign: TextAlign.end,
                                style: theme.textTheme.labelMedium!.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: muted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.headlineLarge),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: theme.textTheme.titleSmall!.copyWith(color: muted),
                    ),
                    const SizedBox(height: 24),
                    ...children,
                    if (footer != null) ...[
                      const Spacer(),
                      const SizedBox(height: 16),
                      footer!,
                    ] else
                      // Inside the fill: a sliver's trailing padding would add
                      // to the screen's height and make it scroll.
                      const SizedBox(height: AppSpacing.screen),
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
