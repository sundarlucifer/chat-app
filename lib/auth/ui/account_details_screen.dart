import 'dart:async';

import 'package:chat_app/auth/bloc/account_details_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/widgets/auth_footer.dart';
import 'package:chat_app/auth/ui/widgets/auth_notice.dart';
import 'package:chat_app/auth/ui/widgets/auth_scaffold.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Step 3 of signup, for a signed-in account without a profile.
class AccountDetailsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AccountDetailsCubit(context.read<AuthRepository>()),
      child: const _AccountDetailsForm(),
    );
  }
}

class _AccountDetailsForm extends StatefulWidget {
  const new();

  @override
  State<_AccountDetailsForm> createState() => _AccountDetailsFormState();
}

class _AccountDetailsFormState extends State<_AccountDetailsForm> {
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  final _username = TextEditingController();
  bool _showPassword = false;

  /// Read once: it is gone by the time signing out redraws the screen.
  late final String _email = context.read<AccountDetailsCubit>().email;

  @override
  void dispose() {
    _password.dispose();
    _displayName.dispose();
    _username.dispose();
    super.dispose();
  }

  AccountDetailsCubit get _cubit => context.read<AccountDetailsCubit>();

  void _submit() {
    FocusScope.of(context).unfocus();
    unawaited(
      _cubit.submit(
        password: _password.text,
        displayName: _displayName.text,
        username: _username.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AccountDetailsCubit, AccountDetailsState>(
      listener: (context, state) {
        if (state is AccountDetailsCompleted) {
          TextInput.finishAutofillContext();
          context.go(AppRoutes.home);
        } else if (state is AccountDetailsAbandoned) {
          context.go(AppRoutes.signUp);
        }
      },
      builder: (context, state) => ListenableBuilder(
        listenable: Listenable.merge([_password, _displayName, _username]),
        builder: (context, _) => _form(state),
      ),
    );
  }

  Widget _scaffold(AccountDetailsState state, List<Widget> children) =>
      AuthScaffold(
        step: 'Step 3 of 3',
        title: 'Almost there',
        subtitle: 'Finish setting up',
        highlight: _email,
        footer: AuthFooter(
          question: 'Not you?',
          action: 'Use a different email',
          onPressed: state is AccountDetailsSubmitting
              ? null
              : _cubit.useDifferentEmail,
        ),
        children: children,
      );

  Widget _form(AccountDetailsState state) {
    final submitting = state is AccountDetailsSubmitting;
    final offline =
        state is AccountDetailsFailed && state.kind == AppErrorKind.network;
    final errors = state is AccountDetailsEditing
        ? state
        : const AccountDetailsEditing();
    final blank =
        _password.text.isEmpty &&
        _displayName.text.isEmpty &&
        _username.text.isEmpty;

    return _scaffold(state, [
      if (state is AccountDetailsFailed)
        AuthNotice(
          child: FailureNotice(kind: state.kind, onRetry: _submit),
        ),
      AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Password',
              controller: _password,
              obscureText: !_showPassword,
              helperText:
                  _password.text.length < AccountDetailsCubit.minPasswordLength
                  ? 'At least 8 characters'
                  : null,
              errorText: switch (errors.passwordError) {
                PasswordError.tooShort => 'Use at least 8 characters.',
                PasswordError.tooLong => "That's too long. Use a shorter one.",
                null => null,
              },
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Hide password' : 'Show password',
                icon: Icon(
                  _showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  // Stays muted when the field is in error.
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                onPressed: offline
                    ? null
                    : () => setState(() => _showPassword = !_showPassword),
              ),
              enabled: !offline,
              readOnly: submitting,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _cubit.passwordChanged(),
            ),
            const SizedBox(height: AppSpacing.fieldGap),
            AppTextField(
              label: 'Display name',
              controller: _displayName,
              errorText: errors.invalidDisplayName
                  ? 'Enter 1–30 characters.'
                  : null,
              enabled: !offline,
              readOnly: submitting,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              onChanged: (_) => _cubit.displayNameChanged(),
            ),
            const SizedBox(height: AppSpacing.fieldGap),
            AppTextField(
              label: 'Username',
              controller: _username,
              prefixText: '@',
              inputFormatters: const [_LowercaseFormatter()],
              helperText: "Permanent. You can't change it later.",
              errorText: errors.usernameTaken
                  ? 'That username is taken.'
                  : errors.invalidUsername
                  ? 'Use 3–20 characters: a–z, 0–9 or _'
                  : null,
              enabled: !offline,
              readOnly: submitting,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newUsername],
              onChanged: (_) => _cubit.usernameChanged(),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.buttonTop),
      AppButton.primary(
        label: 'Create account',
        inProgress: submitting,
        onPressed: offline || blank ? null : _submit,
      ),
    ]);
  }
}

/// Lowercases `A-Z` as they are typed. Other characters keep their length, so
/// the cursor stays put, and are rejected on submit.
class _LowercaseFormatter extends TextInputFormatter {
  const new();

  static final _upper = RegExp('[A-Z]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(
    text: newValue.text.replaceAllMapped(
      _upper,
      (match) => match[0]!.toLowerCase(),
    ),
  );
}
