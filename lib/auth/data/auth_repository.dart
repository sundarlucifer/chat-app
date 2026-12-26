import 'dart:async';

import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Accounts and sessions on Supabase.
///
/// Methods throw [NetworkException] or `ServerException`, and those that say so
/// throw [InvalidEmailException].
class AuthRepository {
  new(this._client, this._connectivity);

  /// How long a request may go unanswered before it counts as offline.
  static const requestTimeout = Duration(seconds: 30);

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;

  /// Whether [email] belongs to a finished account.
  Future<bool> isEmailRegistered(String email) => _run(
    () => _client.rpc<bool>('is_email_registered', params: {'p_email': email}),
  );

  /// Emails a 6-digit code to [email], creating the user if there is none.
  ///
  /// Also completes when the server refuses because it sent a code too
  /// recently: that code is the one to enter. Throws [InvalidEmailException]
  /// when the server rejects the address.
  Future<void> requestCode(String email) => _run(() async {
    try {
      await _client.auth.signInWithOtp(email: email);
    } on AuthApiException catch (error) {
      switch (error.code) {
        case 'over_email_send_rate_limit':
          return;
        case 'validation_failed' || 'email_address_invalid':
          throw const InvalidEmailException();
        default:
          rethrow;
      }
    }
  });

  /// Verifies the address with the emailed [code], signing in.
  ///
  /// False when the server rejects the code; it gives the same answer for a
  /// wrong, a superseded and an expired one.
  Future<bool> verifyCode(String email, String code) => _run(() async {
    try {
      await _client.auth.verifyOTP(
        email: email,
        token: code,
        type: OtpType.email,
      );
      return true;
    } on AuthApiException catch (error) {
      if (error.code == 'otp_expired') return false;
      rethrow;
    }
  });

  /// The address of the signed-in account, or null when signed out.
  String? get signedInEmail => _client.auth.currentUser?.email;

  /// Whether the signed-in account has finished signup.
  Future<bool> hasProfile() => _run(() async {
    // Row level security limits this to the caller's own profile.
    final row = await _client.from('profiles').select('id').maybeSingle();
    return row != null;
  });

  /// Sets the password and creates the signed-in account's profile.
  ///
  /// False when [username] is taken. Safe to repeat after a failure.
  Future<bool> completeSignUp({
    required String password,
    required String displayName,
    required String username,
  }) => _run(() async {
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } on AuthApiException catch (error) {
      // An earlier attempt already set it.
      if (error.code != 'same_password') rethrow;
    }
    final result = await _client.rpc<String>(
      'complete_profile',
      params: {'p_username': username, 'p_display_name': displayName},
    );
    return result != 'username_taken';
  });

  /// Forgets the session on this device, with or without a connection.
  void signOutLocally() {
    // The SDK drops the stored session before it first waits, then tells the
    // server. That request failing changes nothing here.
    _client.auth.signOut(scope: SignOutScope.local).ignore();
  }

  Future<T> _run<T>(Future<T> Function() request) =>
      _connectivity.track(() async {
        try {
          return await request().timeout(requestTimeout);
        } on ClientException {
          throw const NetworkException();
        } on TimeoutException {
          throw const NetworkException();
        } on AuthRetryableFetchException catch (error) {
          // No status code means the server was never reached.
          if (error.statusCode == null) throw const NetworkException();
          throw const ServerException();
        } on AuthException {
          throw const ServerException();
        } on PostgrestException {
          throw const ServerException();
        }
      });
}
