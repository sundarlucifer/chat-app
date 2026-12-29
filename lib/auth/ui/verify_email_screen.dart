import 'dart:async';

import 'package:chat_app/auth/bloc/verify_email_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/auth_notice.dart';
import 'package:chat_app/auth/ui/widgets/auth_scaffold.dart';
import 'package:chat_app/auth/ui/widgets/code_input.dart';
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

/// Step 2 of signup.
class VerifyEmailScreen extends StatelessWidget {
  const new({required this.email, super.key});

  /// Where the code was sent.
  final String email;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          VerifyEmailCubit(context.read<AuthRepository>(), email),
      // Not lazy: creating it records when the code was sent.
      lazy: false,
      child: const _VerifyEmailForm(),
    );
  }
}

class _VerifyEmailForm extends StatefulWidget {
  const new();

  @override
  State<_VerifyEmailForm> createState() => _VerifyEmailFormState();
}

class _VerifyEmailFormState extends State<_VerifyEmailForm> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  VerifyEmailCubit get _cubit => context.read<VerifyEmailCubit>();

  void _submit() {
    _focus.unfocus();
    unawaited(_cubit.submit(_code.text));
  }

  void _resend() => unawaited(_cubit.resend());

  void _retry() => unawaited(_cubit.retry(_code.text));

  void _back() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.signUp);

  void _onStatus(BuildContext context, VerifyEmailState state) {
    switch (state.status) {
      case VerifyEmailStatus.resent:
        _code.clear();
        _focus.requestFocus();
      case VerifyEmailStatus.verified:
        context.go(AppRoutes.accountDetails);
      case VerifyEmailStatus.finished:
        context.go(AppRoutes.home);
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VerifyEmailCubit, VerifyEmailState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatus,
      builder: (context, state) {
        final status = state.status;
        final failure = state.failure;
        final offline = failure == AppErrorKind.network;
        final rejected =
            status == VerifyEmailStatus.wrongCode ||
            status == VerifyEmailStatus.expiredCode;
        final notice = switch (status) {
          VerifyEmailStatus.wrongCode => const SystemMessage(
            icon: Icons.error_outline,
            title: "That code isn't right",
            message: 'Check the latest email and re-enter it.',
          ),
          VerifyEmailStatus.expiredCode => SystemMessage(
            icon: Icons.error_outline,
            title: 'That code expired',
            message: 'Codes last 1 hour.',
            actionLabel: 'Send a new code',
            onAction: state.resendIn > 0 ? null : _resend,
          ),
          VerifyEmailStatus.resent => const SystemMessage(
            icon: Icons.check_circle_outline,
            success: true,
            title: 'New code sent',
            message: 'Check your inbox and spam folder.',
          ),
          VerifyEmailStatus.failed => FailureNotice(
            kind: failure!,
            onRetry: _retry,
          ),
          _ => null,
        };

        return PopScope(
          canPop: !state.busy,
          child: AuthScaffold(
            step: 'Step 2 of 3',
            onBack: _back,
            title: 'Check your email',
            subtitle: 'Enter the 6-digit code we sent to',
            highlight: _cubit.email,
            children: [
              if (notice != null) AuthNotice(child: notice),
              CodeInput(
                controller: _code,
                focusNode: _focus,
                length: VerifyEmailCubit.codeLength,
                enabled: !offline,
                readOnly: state.busy,
                hasError: rejected,
                onChanged: (_) => _cubit.codeChanged(),
                onSubmitted: _submit,
              ),
              const SizedBox(height: 2),
              ResendRow(
                secondsLeft: state.resendIn,
                onResend: offline || state.busy ? null : _resend,
              ),
              const SizedBox(height: AppSpacing.buttonTop - 14),
              ValueListenableBuilder(
                valueListenable: _code,
                builder: (context, value, _) => AppButton.primary(
                  label: 'Verify',
                  inProgress: status == VerifyEmailStatus.submitting,
                  onPressed:
                      offline ||
                          rejected ||
                          state.busy ||
                          value.text.length < VerifyEmailCubit.codeLength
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
