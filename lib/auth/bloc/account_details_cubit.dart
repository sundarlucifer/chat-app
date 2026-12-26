import 'dart:convert';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'account_details_state.dart';

/// Step 3 of signup: password, display name and username.
class AccountDetailsCubit extends Cubit<AccountDetailsState> {
  new(this._auth) : super(const AccountDetailsEditing());

  static const minPasswordLength = 8;

  /// The most the server's password hash takes.
  static const maxPasswordBytes = 72;

  /// In code points, as the database counts it.
  static const maxDisplayNameLength = 30;

  static final _username = RegExp(r'^[a-z0-9_]{3,20}$');

  final AuthRepository _auth;

  /// The signed-in address.
  String get email => _auth.signedInEmail ?? '';

  void passwordChanged() => _edited(password: true);

  void displayNameChanged() => _edited(displayName: true);

  void usernameChanged() => _edited(username: true);

  Future<void> submit({
    required String password,
    required String displayName,
    required String username,
  }) async {
    if (state is AccountDetailsSubmitting) return;
    final name = displayName.trim();
    final handle = username.toLowerCase();
    final errors = AccountDetailsEditing(
      passwordError: password.length < minPasswordLength
          ? PasswordError.tooShort
          : utf8.encode(password).length > maxPasswordBytes
          ? PasswordError.tooLong
          : null,
      invalidDisplayName:
          name.isEmpty || name.runes.length > maxDisplayNameLength,
      invalidUsername: !_username.hasMatch(handle),
    );
    if (errors.hasErrors) {
      emit(errors);
      return;
    }
    emit(const AccountDetailsSubmitting());
    try {
      final created = await _auth.completeSignUp(
        password: password,
        displayName: name,
        username: handle,
      );
      _finish(
        created
            ? const AccountDetailsCompleted()
            : const AccountDetailsEditing(usernameTaken: true),
      );
    } on Object catch (error) {
      _finish(AccountDetailsFailed(AppErrorKind.of(error)));
    }
  }

  /// Signs out, unless a submit is under way: it could otherwise reserve the
  /// username under the abandoned email.
  void useDifferentEmail() {
    if (state is AccountDetailsSubmitting) return;
    _auth.signOutLocally();
    emit(const AccountDetailsAbandoned());
  }

  /// Clears the edited field's error.
  void _edited({
    bool password = false,
    bool displayName = false,
    bool username = false,
  }) {
    final current = state;
    if (current is AccountDetailsFailed) {
      emit(const AccountDetailsEditing());
    } else if (current is AccountDetailsEditing) {
      emit(
        AccountDetailsEditing(
          passwordError: password ? null : current.passwordError,
          invalidDisplayName: !displayName && current.invalidDisplayName,
          invalidUsername: !username && current.invalidUsername,
          usernameTaken: !username && current.usernameTaken,
        ),
      );
    }
  }

  void _finish(AccountDetailsState result) {
    if (!isClosed) emit(result);
  }
}
