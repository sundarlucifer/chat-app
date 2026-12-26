import 'package:chat_app/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Six digit cells, grouped 3 + 3, typed into through one invisible field.
class CodeInput extends StatelessWidget {
  const new({
    required this.controller,
    required this.focusNode,
    required this.length,
    this.enabled = true,
    this.readOnly = false,
    this.hasError = false,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  static const double _cellWidth = 44;
  static const double _cellHeight = 60;
  static const double _gap = 8;

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool enabled;

  /// Keeps the enabled look but takes no input.
  final bool readOnly;
  final bool hasError;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outline;
    return Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final code = controller.text;
              final typing = enabled && !readOnly && focusNode.hasFocus;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < length; i++) ...[
                    if (i == length ~/ 2) ...[
                      const SizedBox(width: _gap),
                      SizedBox(
                        width: _gap,
                        height: 2,
                        child: ColoredBox(color: line),
                      ),
                    ],
                    if (i > 0) const SizedBox(width: _gap),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _cellWidth),
                        child: _Cell(
                          digit: i < code.length ? code[i] : null,
                          current: typing && !hasError && i == code.length,
                          enabled: enabled,
                          hasError: hasError,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            alwaysIncludeSemantics: true,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              enabled: enabled,
              readOnly: readOnly,
              expands: true,
              maxLines: null,
              showCursor: false,
              enableInteractiveSelection: false,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(length),
              ],
              decoration: const InputDecoration(labelText: 'Code'),
              // Typing always adds to the end, wherever the tap landed.
              onTap: () => controller.selection = TextSelection.collapsed(
                offset: controller.text.length,
              ),
              onChanged: onChanged,
              onSubmitted: (_) => onSubmitted?.call(),
            ),
          ),
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const new({
    required this.digit,
    required this.current,
    required this.enabled,
    required this.hasError,
  });

  static const double _radius = 14;

  final String? digit;

  /// Where the next digit goes: outlined, with a caret.
  final bool current;
  final bool enabled;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final opacity = enabled ? 1.0 : AppTheme.disabledOpacity;
    final text = digit;
    final outline = hasError
        ? scheme.error
        : current
        ? scheme.primary
        : null;

    return Opacity(
      opacity: opacity,
      child: Container(
        height: CodeInput._cellHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(_radius),
          border: outline == null
              ? null
              : Border.all(color: outline, width: 1.5),
        ),
        child: text != null
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: theme.textTheme.headlineSmall!.copyWith(
                    color: hasError ? scheme.error : null,
                  ),
                ),
              )
            : current
            ? SizedBox(
                width: 2,
                height: 22,
                child: ColoredBox(color: scheme.primary),
              )
            : null,
      ),
    );
  }
}
