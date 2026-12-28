import 'package:chat_app/chat/bloc/chat_state.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:material_ui/material_ui.dart';

/// Above the oldest message shown, while the chat has older ones to fetch. The
/// list builds it only near the top, which is what asks for the next page.
class OlderMessagesHeader extends StatefulWidget {
  const new({
    required this.status,
    required this.oldestId,
    required this.onLoad,
    required this.onRetry,
    super.key,
  });

  /// Its height while idle or loading, which stays at the start of the chat:
  /// shrinking the top of a list scrolled to it would move the messages.
  static const double height = 38;

  final OlderMessages status;

  /// The oldest message shown, so that each page is asked for once.
  final String oldestId;

  final VoidCallback onLoad;
  final VoidCallback onRetry;

  @override
  State<OlderMessagesHeader> createState() => _OlderMessagesHeaderState();
}

class _OlderMessagesHeaderState extends State<OlderMessagesHeader> {
  String? _askedBefore;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(OlderMessagesHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ask();
  }

  void _ask() {
    if (widget.status != OlderMessages.idle) return;
    if (widget.oldestId == _askedBefore) return;
    _askedBefore = widget.oldestId;
    // The state must not change while the list is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoad();
    });
  }

  @override
  Widget build(BuildContext context) => switch (widget.status) {
    OlderMessages.idle => const SizedBox(height: OlderMessagesHeader.height),
    OlderMessages.loading => const SizedBox(
      height: OlderMessagesHeader.height,
      child: LoadingView(compact: true),
    ),
    OlderMessages.failed => _RetryChip(onRetry: widget.onRetry),
  };
}

/// An outlined chip, as an error inside a thread is never shaped like a bubble.
/// All of it retries, with the space around it in the tap target.
class _RetryChip extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  static const double _textSize = 12;
  static const double _lineHeight = 20;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium!.copyWith(
      fontSize: _textSize,
      height: _lineHeight / _textSize,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Center(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onRetry,
            borderRadius: AppRadii.chip,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outline),
                  borderRadius: AppRadii.chip,
                ),
                child: Padding(
                  // 6 and 14 inside the 1 wide border.
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 7,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      Text('Couldn’t load older messages', style: style),
                      Text(
                        'Try again',
                        style: style.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
