import 'package:chat_app/core/widgets/text_link.dart';
import 'package:material_ui/material_ui.dart';

/// "Didn't get it?" with the resend link, which counts down while it waits.
class ResendRow extends StatelessWidget {
  const new({required this.secondsLeft, required this.onResend, super.key});

  final int secondsLeft;

  /// Null disables the link, as does a running countdown.
  final VoidCallback? onResend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waiting = secondsLeft > 0;
    final minutes = secondsLeft ~/ Duration.secondsPerMinute;
    final seconds = '${secondsLeft % Duration.secondsPerMinute}'.padLeft(
      2,
      '0',
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              "Didn't get it?",
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            TextLink(
              label: waiting ? 'Resend in $minutes:$seconds' : 'Resend code',
              onPressed: waiting ? null : onResend,
              alignment: AlignmentDirectional.centerEnd,
            ),
          ],
        ),
      ),
    );
  }
}
