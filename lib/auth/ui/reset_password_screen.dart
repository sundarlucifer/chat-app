import 'dart:async';

import 'package:chat_app/auth/bloc/reset_password_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/auth_notice.dart';
import 'package:chat_app/auth/ui/widgets/auth_scaffold.dart';
import 'package:chat_app/auth/ui/widgets/code_input.dart';
import 'package:chat_app/auth/ui/widgets/password_field.dart';
import 'package:chat_app/auth/ui/widgets/resend_row.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The emailed reset code and the new password.
class ResetPasswordScreen extends StatelessWidget {
  const new({required this.email, super.key});

  /// Where the code was sent.
  final String email;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          ResetPasswordCubit(context.read<AuthRepository>(), email),
      // Not lazy: creating it starts the resend countdown.
      lazy: false,
      child: const _ResetPasswordForm(),
    );
  }
}

class _ResetPasswordForm extends StatefulWidget {
  const new();

  @override
  State<_ResetPasswordForm> createState() => _ResetPasswordFormState();
}

class _ResetPasswordFormState extends State<_ResetPasswordForm> {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _password = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    _password.dispose();
    super.dispose();
  }

  ResetPasswordCubit get _cubit => context.read<ResetPasswordCubit>();

  void _submit() {
    // The keyboard's action on the code comes before there is a password.
    if (_password.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    unawaited(_cubit.submit(code: _code.text, password: _password.text));
  }

  void _resend() => unawaited(_cubit.resend());

  void _retry() =>
      unawaited(_cubit.retry(code: _code.text, password: _password.text));

  void _back() {
    // The request under way may sign in, and its result shouldn't be dropped.
    if (_cubit.state.busy) return;
    context.canPop() ? context.pop() : context.go(AppRoutes.forgotPassword);
  }

  void _onStatus(BuildContext context, ResetPasswordState state) {
    switch (state.status) {
      case ResetPasswordStatus.resent:
        _code.clear();
        _codeFocus.requestFocus();
      case ResetPasswordStatus.unfinished:
        context.go(AppRoutes.accountDetails);
      case ResetPasswordStatus.finished:
        context.go(AppRoutes.home);
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ResetPasswordCubit, ResetPasswordState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatus,
      builder: (context, state) {
        final status = state.status;
        final failure = state.failure;
        final offline = failure == AppErrorKind.network;
        final rejected = status == ResetPasswordStatus.badCode;
        final notice = switch (status) {
          ResetPasswordStatus.badCode => const SystemMessage(
            icon: Icons.error_outline,
            title: "That code didn't work",
            message:
                'It may be wrong or expired. Re-enter it or get a new one.',
          ),
          ResetPasswordStatus.resent => const SystemMessage(
            icon: Icons.check_circle_outline,
            success: true,
            title: 'New code sent',
            message: 'Check your inbox and spam folder.',
          ),
          ResetPasswordStatus.failed => FailureNotice(
            kind: failure!,
            onRetry: _retry,
          ),
          _ => null,
        };

        return PopScope(
          canPop: !state.busy,
          child: AuthScaffold(
            onBack: _back,
            title: 'New password',
            subtitle: 'Enter the code sent to',
            highlight: _cubit.email,
            children: [
              if (notice != null) AuthNotice(child: notice),
              CodeInput(
                controller: _code,
                focusNode: _codeFocus,
                length: ResetPasswordCubit.codeLength,
                enabled: !offline,
                readOnly: state.busy || state.codeAccepted,
                hasError: rejected,
                onChanged: (_) => _cubit.codeChanged(),
                onSubmitted: _submit,
              ),
              const SizedBox(height: 2),
              ResendRow(
                secondsLeft: state.resendIn,
                onResend: offline || state.busy || state.codeAccepted
                    ? null
                    : _resend,
              ),
              const SizedBox(height: AppSpacing.buttonTop - 14),
              PasswordField(
                label: 'New password',
                controller: _password,
                helperText: 'At least 8 characters',
                errorText: switch (state.passwordError) {
                  PasswordError.tooShort => 'Use at least 8 characters.',
                  PasswordError.tooLong =>
                    "That's too long. Use a shorter one.",
                  null => null,
                },
                enabled: !offline,
                readOnly: state.busy,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => _cubit.passwordChanged(),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.buttonTop),
              ListenableBuilder(
                listenable: Listenable.merge([_code, _password]),
                builder: (context, _) => AppButton.primary(
                  label: 'Save password',
                  inProgress: status == ResetPasswordStatus.submitting,
                  onPressed:
                      offline ||
                          rejected ||
                          state.busy ||
                          state.passwordError != null ||
                          _password.text.isEmpty ||
                          _code.text.length < ResetPasswordCubit.codeLength
                      ? null
                      : _submit,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
