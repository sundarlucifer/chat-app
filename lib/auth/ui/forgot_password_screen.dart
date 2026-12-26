import 'dart:async';

import 'package:chat_app/auth/bloc/forgot_password_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/auth_notice.dart';
import 'package:chat_app/auth/ui/widgets/auth_scaffold.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Where a password reset starts: the account's email.
class ForgotPasswordScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ForgotPasswordCubit(context.read<AuthRepository>()),
      child: const _ForgotPasswordForm(),
    );
  }
}

class _ForgotPasswordForm extends StatefulWidget {
  const new();

  @override
  State<_ForgotPasswordForm> createState() => _ForgotPasswordFormState();
}

class _ForgotPasswordFormState extends State<_ForgotPasswordForm> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    unawaited(context.read<ForgotPasswordCubit>().submit(_email.text));
  }

  void _back() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.login);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ForgotPasswordCubit, ForgotPasswordState>(
      listener: (context, state) {
        if (state is ForgotPasswordCodeRequested) {
          unawaited(context.push(AppRoutes.resetPasswordFor(state.email)));
        }
      },
      builder: (context, state) {
        final submitting = state is ForgotPasswordSubmitting;
        final offline =
            state is ForgotPasswordFailed && state.kind == AppErrorKind.network;
        final invalid = state is ForgotPasswordEditing && state.invalidEmail;

        return AuthScaffold(
          onBack: _back,
          title: 'Forgot your password?',
          subtitle: "Enter your email and we'll send you a 6-digit code.",
          children: [
            if (state is ForgotPasswordFailed)
              AuthNotice(
                child: FailureNotice(kind: state.kind, onRetry: _submit),
              ),
            AppTextField(
              label: 'Email',
              controller: _email,
              autofocus: true,
              errorText: invalid ? 'Enter a valid email address.' : null,
              enabled: !offline,
              readOnly: submitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onChanged: (_) =>
                  context.read<ForgotPasswordCubit>().emailChanged(),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.buttonTop),
            ValueListenableBuilder(
              valueListenable: _email,
              builder: (context, value, _) => AppButton.primary(
                label: 'Send code',
                inProgress: submitting,
                onPressed: offline || value.text.trim().isEmpty
                    ? null
                    : _submit,
              ),
            ),
          ],
        );
      },
    );
  }
}
