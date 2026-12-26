import 'dart:async';

import 'package:chat_app/auth/bloc/sign_up_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/auth_scaffold.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Step 1 of signup.
class SignUpScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SignUpCubit(context.read<AuthRepository>()),
      child: const _SignUpForm(),
    );
  }
}

class _SignUpForm extends StatefulWidget {
  const new();

  @override
  State<_SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<_SignUpForm> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    unawaited(context.read<SignUpCubit>().submit(_email.text));
  }

  void _logIn() => unawaited(context.push(AppRoutes.login));

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignUpCubit, SignUpState>(
      listener: (context, state) {
        if (state is SignUpCodeRequested) {
          unawaited(context.push(AppRoutes.verifyEmailFor(state.email)));
        }
      },
      builder: (context, state) {
        final submitting = state is SignUpSubmitting;
        final offline =
            state is SignUpFailed && state.kind == AppErrorKind.network;
        final invalid = state is SignUpEditing && state.invalidEmail;
        final registered = state is SignUpEmailRegistered;

        return AuthScaffold(
          step: 'Step 1 of 3',
          title: 'Say hello',
          subtitle: 'Create an account to start chatting.',
          footer: _LoginFooter(onPressed: submitting ? null : _logIn),
          children: [
            if (registered)
              _Notice(
                child: SystemMessage(
                  icon: Icons.error_outline,
                  title: 'This email already has an account',
                  actionLabel: 'Log in instead',
                  onAction: _logIn,
                ),
              ),
            if (state is SignUpFailed)
              _Notice(
                child: _Failure(kind: state.kind, onRetry: _submit),
              ),
            AppTextField(
              label: 'Email',
              controller: _email,
              hintText: 'you@example.com',
              helperText: invalid || registered
                  ? null
                  : "We'll send a 6-digit code to this address.",
              errorText: invalid ? 'Enter a valid email address.' : null,
              hasError: registered,
              enabled: !offline,
              readOnly: submitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onChanged: (_) => context.read<SignUpCubit>().emailChanged(),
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

class _Notice extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Align(alignment: AlignmentDirectional.centerStart, child: child),
    );
  }
}

class _Failure extends StatelessWidget {
  const new({required this.kind, required this.onRetry});

  final AppErrorKind kind;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (kind) {
      AppErrorKind.network => (
        Icons.wifi_off,
        'No connection',
        "You can continue once you're back online.",
      ),
      AppErrorKind.unexpected => (
        Icons.error_outline,
        'Something went wrong',
        "That's on our side. Try again.",
      ),
    };
    return SystemMessage(
      icon: icon,
      title: title,
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}

class _LoginFooter extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          'Have an account?',
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        TextLink(
          label: 'Log in',
          onPressed: onPressed,
          alignment: Alignment.center,
        ),
      ],
    );
  }
}
