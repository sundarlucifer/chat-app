import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/chat/ui/rune_limit_formatter.dart';
import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Where a message is written. Enter adds a line; only the button sends.
class Composer extends StatefulWidget {
  const new({required this.onSend, super.key});

  /// Called with the trimmed text, which is never empty. False puts the draft
  /// back in the field.
  final Future<bool> Function(String text) onSend;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  static const int _maxLines = 6;

  /// The length from which the counter shows (Q56).
  static const int _countFrom = 3800;

  static const double _side = 18;
  static const double _inset = 12;
  static const double _countGap = 4;
  static const double _countSize = 11;
  static const double _countLine = 24;
  static const double _buttonGap = 8;

  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final draft = _controller.value;
    final text = draft.text.trim();
    if (text.isEmpty) return;
    // At once, so that a second tap can't send it twice.
    _controller.clear();
    final queued = await widget.onSend(text);
    // Text written since then is kept instead.
    if (queued || !mounted || _controller.text.isNotEmpty) return;
    _controller.value = draft;
  }

  /// With a thousands separator, for [count] from 1,000 to 999,999.
  static String _grouped(int count) =>
      '${count ~/ 1000},${'${count % 1000}'.padLeft(3, '0')}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) {
          final length = value.text.runes.length;
          final counting = length >= _countFrom;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: AppRadii.composer,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: _maxLines,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          textCapitalization: TextCapitalization.sentences,
                          inputFormatters: const [
                            RuneLimitFormatter(
                              MessagesRepository.maxBodyLength,
                            ),
                          ],
                          style: theme.textTheme.bodyLarge,
                          // The box around it draws the fill, so that it
                          // takes in the counter too.
                          decoration: InputDecoration(
                            hintText: 'Message',
                            isDense: true,
                            filled: false,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.fromLTRB(
                              _side,
                              _inset,
                              _side,
                              counting ? _countGap : _inset,
                            ),
                          ),
                        ),
                      ),
                      if (counting)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            _side,
                            0,
                            _side,
                            _inset,
                          ),
                          // A minimum, so that large text takes only the
                          // height it needs.
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: _countLine,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              heightFactor: 1,
                              child: Text(
                                '${_grouped(length)} / '
                                '${_grouped(MessagesRepository.maxBodyLength)}',
                                textAlign: TextAlign.end,
                                style: theme.textTheme.bodySmall!.copyWith(
                                  fontSize: _countSize,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: _buttonGap),
              _SendButton(onPressed: value.text.trim().isEmpty ? null : _send),
            ],
          );
        },
      ),
    );
  }
}

/// Shaped like a sent message.
class _SendButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback? onPressed;

  static const double _size = 48;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Send',
      iconSize: _iconSize,
      icon: const Icon(Icons.arrow_upward),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(_size),
        foregroundColor: scheme.onPrimary,
        backgroundColor: scheme.primary,
        disabledForegroundColor: theme.extension<AppColors>()!.disabled,
        disabledBackgroundColor: scheme.surfaceContainerHighest,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.sent),
      ),
    );
  }
}
