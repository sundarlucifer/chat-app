import 'dart:async';

import 'package:chat_app/auth/bloc/login_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/auth_footer.dart';
import 'package:chat_app/auth/ui/widgets/auth_notice.dart';
import 'package:chat_app/auth/ui/widgets/auth_scaffold.dart';
import 'package:chat_app/auth/ui/widgets/password_field.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LoginCubit(context.read<AuthRepository>()),
      child: const _LoginForm(),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const new();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  /// Less than the usual margin: the link's tap target above already has
  /// space under its text.
  static const double _buttonGap = 10;

  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _filled =>
      _email.text.trim().isNotEmpty && _password.text.isNotEmpty;

  void _submit() {
    if (!_filled) return;
    FocusScope.of(context).unfocus();
    unawaited(
      context.read<LoginCubit>().submit(
        email: _email.text,
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state is LoginSucceeded) {
          TextInput.finishAutofillContext();
          context.go(
            state.finished ? AppRoutes.home : AppRoutes.accountDetails,
          );
        }
      },
      builder: (context, state) => ListenableBuilder(
        listenable: Listenable.merge([_email, _password]),
        builder: (context, _) => _form(state),
      ),
    );
  }

  Widget _form(LoginState state) {
    final submitting = state is LoginSubmitting;
    final offline = state is LoginFailed && state.kind == AppErrorKind.network;

    // Leaving mid-request would drop the result and keep the session, so
    // system back waits, like the footer link.
    return PopScope(
      canPop: !submitting,
      child: AuthScaffold(
        title: 'Welcome back',
        subtitle: 'Log in to pick up where you left off.',
        footer: AuthFooter(
          question: 'New here?',
          action: 'Create account',
          onPressed: submitting ? null : () => context.go(AppRoutes.signUp),
        ),
        children: [
          if (state is LoginEditing && state.invalidCredentials)
            const AuthNotice(
              child: SystemMessage(
                icon: Icons.error_outline,
                title: 'Wrong email or password',
                message: 'Check both and retype them.',
              ),
            ),
          if (state is LoginFailed)
            AuthNotice(
              child: FailureNotice(kind: state.kind, onRetry: _submit),
            ),
          AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Email',
                  controller: _email,
                  hintText: 'you@example.com',
                  enabled: !offline,
                  readOnly: submitting,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  onChanged: (_) => context.read<LoginCubit>().edited(),
                ),
                const SizedBox(height: AppSpacing.fieldGap),
                PasswordField(
                  controller: _password,
                  enabled: !offline,
                  readOnly: submitting,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onChanged: (_) => context.read<LoginCubit>().edited(),
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextLink(
                label: 'Forgot password?',
                alignment: AlignmentDirectional.centerEnd,
                onPressed: submitting
                    ? null
                    : () => unawaited(context.push(AppRoutes.forgotPassword)),
              ),
            ),
          ),
          const SizedBox(height: _buttonGap),
          AppButton.primary(
            label: 'Log in',
            inProgress: submitting,
            onPressed: offline || !_filled ? null : _submit,
          ),
        ],
      ),
    );
  }
}
