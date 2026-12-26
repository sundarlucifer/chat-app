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
