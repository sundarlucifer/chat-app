import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/widgets/centered_scroll_view.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:material_ui/material_ui.dart';

/// A screen that failed to load, shaped like a received message, with
/// "Try again" (Q68).
class ErrorView extends StatelessWidget {
  const new({required this.kind, required this.onRetry, super.key});

  final AppErrorKind kind;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return CenteredScrollView(
      child: FailureNotice(
        kind: kind,
        onRetry: onRetry,
        unexpectedMessage: "That's on our side.",
      ),
    );
  }
}
