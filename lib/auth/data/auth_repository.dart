import 'dart:async';

import 'package:chat_app/auth/data/invalid_email_exception.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/db/wipe.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Accounts and sessions on Supabase.
///
/// Methods throw [NetworkException] or `ServerException`, and those that say so
/// throw [InvalidEmailException].
class AuthRepository {
  new(
    this._client,
    this._connectivity,
    this._database, {
    this.beforeSignOut = const [],
  });

  /// How long a request may go unanswered before it counts as offline.
  static const requestTimeout = Duration(seconds: 30);

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;
  final AppDatabase _database;

  /// What [logOut] does first, while the session can still make requests. A
  /// step that throws stops the log out.
  final List<Future<void> Function()> beforeSignOut;

  /// How many display names have been saved, to spot a fetch that is older
  /// than the latest save.
  int _profileSaves = 0;

  /// Whether [email] belongs to a finished account.
  Future<bool> isEmailRegistered(String email) => _run(
    () => _client.rpc<bool>('is_email_registered', params: {'p_email': email}),
  );

  /// Emails a 6-digit code to [email], creating the user if there is none.
  ///
  /// Also completes when the server refuses because it sent a code too
  /// recently: that code is the one to enter. Throws [InvalidEmailException]
  /// when the server rejects the address.
  Future<void> requestCode(String email) =>
      _sendCode(() => _client.auth.signInWithOtp(email: email));

  /// Emails a 6-digit password reset code to [email], if it has an account.
  ///
  /// Completes and throws as [requestCode] does.
  Future<void> requestResetCode(String email) =>
      _sendCode(() => _client.auth.resetPasswordForEmail(email));

  /// Verifies the address with the emailed [code], signing in.
  ///
  /// False when the server rejects the code; it gives the same answer for a
  /// wrong, a superseded and an expired one.
  Future<bool> verifyCode(String email, String code) =>
      _verify(email, code, OtpType.email);

  /// Signs in with the emailed reset [code], so that [setPassword] can follow.
  ///
  /// False when the server rejects the code, as [verifyCode] does.
  Future<bool> verifyResetCode(String email, String code) =>
      _verify(email, code, OtpType.recovery);

  /// Replaces the password of the account that [verifyResetCode] signed in,
  /// leaving its other sessions signed in (Q7).
  ///
  /// Safe to repeat after a failure.
  Future<void> setPassword(String password) => _run(
    () => _client.rpc<void>('reset_password', params: {'p_password': password}),
  );

  /// Signs in to an existing account.
  ///
  /// False when the server refuses the credentials. An unverified address gets
  /// the same answer (Q73).
  Future<bool> logIn(String email, String password) => _run(() async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
      return true;
    } on AuthApiException catch (error) {
      switch (error.code) {
        case 'invalid_credentials' ||
            'email_not_confirmed' ||
            'validation_failed':
          return false;
        default:
          rethrow;
      }
    }
  });

  /// Fires when the server ends the session, such as by rejecting its refresh.
  /// Signing out on this device does not count. Local data stays (Q21).
  Stream<void> get sessionExpired => _client.auth.onAuthStateChange
      // A refresh that could not reach the server is retried by the SDK, and
      // the session stays, so there is nothing to do with its error.
      .handleError((Object _) {})
      .where(
        (state) => switch (state.signOutReason) {
          null || SignOutReason.userInitiated => false,
          _ => true,
        },
      )
      .map((_) {});

  /// The address of the signed-in account, or null when signed out.
  String? get signedInEmail => _client.auth.currentUser?.email;

  /// Whether the signed-in account has finished signup.
  ///
  /// Once it is known to have, the answer comes from this device and needs no
  /// connection.
  Future<bool> hasProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ServerException();
    if (await _isCompleted(userId)) return true;
    final row = await _run(
      () => _client
          .from('profiles')
          .select(_profileColumns)
          .eq('id', userId)
          .maybeSingle(),
    );
    if (row != null) {
      await _cacheProfile(userId, row);
      await _markCompleted(userId);
    }
    return row != null;
  }

  /// The signed-in account's profile as cached on this device, or null while
  /// there is none. Needs no connection.
  Stream<Profile?> watchProfile() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value(null);
    final query = _database.select(_database.cachedProfiles)
      ..where((row) => row.userId.equals(userId));
    return query.watchSingleOrNull().map(
      (row) => row == null
          ? null
          : Profile(username: row.username, displayName: row.displayName),
    );
  }

  /// Fetches the signed-in account's profile into the cache.
  Future<void> refreshProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ServerException();
    final savesAtStart = _profileSaves;
    final row = await _run(
      () => _client
          .from('profiles')
          .select(_profileColumns)
          .eq('id', userId)
          .single(),
    );
    if (_profileSaves == savesAtStart) await _cacheProfile(userId, row);
  }

  /// Changes the signed-in account's display name. [displayName] must already
  /// be trimmed and 1 to 30 code points long.
  Future<void> updateDisplayName(String displayName) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ServerException();
    final row = await _run(
      () => _client
          .from('profiles')
          .update({'display_name': displayName})
          .eq('id', userId)
          .select(_profileColumns)
          .single(),
    );
    _profileSaves++;
    await _cacheProfile(userId, row);
  }

  /// Sets the password and creates the signed-in account's profile.
  ///
  /// False when [username] is taken. Safe to repeat after a failure.
  Future<bool> completeSignUp({
    required String password,
    required String displayName,
    required String username,
  }) => _run(() async {
    final userId = _client.auth.currentUser?.id;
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
    if (result == 'username_taken') return false;
    if (userId != null) {
      // Otherwise an earlier attempt's values stand, which these may not be.
      if (result == 'created') {
        await _cacheProfile(userId, {
          'username': username,
          'display_name': displayName,
        });
      }
      await _markCompleted(userId);
    }
    return true;
  });

  /// Forgets the session on this device, with or without a connection.
  void signOutLocally() {
    // The SDK drops the stored session before it first waits, then tells the
    // server. That request failing changes nothing here.
    _client.auth.signOut().ignore();
  }

  /// Ends the session on the server and on this device, and wipes the local
  /// database.
  ///
  /// When it throws before signing out, the account is still logged in and
  /// nothing is wiped. A failing wipe throws after signing out, leaving the
  /// data for [logOutAnyway] to retry.
  Future<void> logOut() async {
    // Timed one by one: a timeout abandons its own future without stopping it,
    // which must not let what follows run.
    for (final step in beforeSignOut) {
      await _run(step);
    }
    await _run(_refreshExpiredSession);
    await _run(_revokeSession);
    await logOutAnyway();
  }

  /// Signs out on this device and wipes the local database, with or without a
  /// connection. Skips [beforeSignOut].
  Future<void> logOutAnyway() async {
    // Signing out first stops a late response from refilling the database.
    signOutLocally();
    await _database.wipe();
  }

  /// Renews an expired access token: the server refuses one in the same way
  /// whether or not its session is still live.
  Future<void> _refreshExpiredSession() async {
    if (!(_client.auth.currentSession?.isExpired ?? false)) return;
    try {
      await _client.auth.refreshSession();
    } on AuthException {
      // The SDK drops the session when the server rejects the refresh, which
      // means it has already ended.
      if (_client.auth.currentSession != null) rethrow;
    }
  }

  /// Asks the server to end this session and leaves the stored one alone:
  /// the SDK's `signOut` drops it even when the server is never told.
  Future<void> _revokeSession() async {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) return;
    try {
      await _client.auth.admin.signOut(token, scope: SignOutScope.local);
    } on AuthException catch (error) {
      // The server no longer knows the session, so there is nothing to end.
      if (!const {'401', '403', '404'}.contains(error.statusCode)) rethrow;
    }
  }

  Future<void> _sendCode(Future<void> Function() send) => _run(() async {
    try {
      await send();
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

  Future<bool> _verify(String email, String code, OtpType type) =>
      _run(() async {
        try {
          await _client.auth.verifyOTP(email: email, token: code, type: type);
          return true;
        } on AuthApiException catch (error) {
          if (error.code == 'otp_expired') return false;
          rethrow;
        }
      });

  static const _profileColumns = 'username, display_name';

  Future<void> _cacheProfile(String userId, Map<String, dynamic> row) async {
    // A response can arrive after this account left, and after a wipe.
    if (_client.auth.currentUser?.id != userId) return;
    await _database
        .into(_database.cachedProfiles)
        .insertOnConflictUpdate(
          CachedProfilesCompanion.insert(
            userId: userId,
            username: row['username'] as String,
            displayName: row['display_name'] as String,
          ),
        );
  }

  Future<bool> _isCompleted(String userId) async {
    final query = _database.select(_database.completedAccounts)
      ..where((row) => row.userId.equals(userId));
    return await query.getSingleOrNull() != null;
  }

  Future<void> _markCompleted(String userId) async {
    // As in _cacheProfile.
    if (_client.auth.currentUser?.id != userId) return;
    await _database
        .into(_database.completedAccounts)
        .insertOnConflictUpdate(
          CompletedAccountsCompanion.insert(userId: userId),
        );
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
