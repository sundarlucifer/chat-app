import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/data/supabase_request.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// This device's side of Firebase Cloud Messaging, and the token the server
/// addresses pushes to. Android only.
class PushRepository {
  new(
    this._client,
    this._connectivity, {
    required this._initialize,
    required this._fetchToken,
    required this._tokenRefreshes,
    this._supported = true,
    this._logger = const AppLogger(),
  });

  /// Reads the Firebase config that the Android build took from
  /// `google-services.json`.
  factory firebase(
    SupabaseClient client,
    ConnectivityRepository connectivity,
  ) => PushRepository(
    client,
    connectivity,
    initialize: Firebase.initializeApp,
    // The token API is deprecated for installation IDs, but FCM sends to
    // those are not known to work yet (decision on issue #38).
    // ignore: deprecated_member_use
    fetchToken: () => FirebaseMessaging.instance.getToken(),
    // Deprecated along with `getToken`.
    // ignore: deprecated_member_use
    tokenRefreshes: () => FirebaseMessaging.instance.onTokenRefresh,
    // A browser build has no push (Q78).
    supported: !kIsWeb,
  );

  /// How long FCM or the server may go without answering.
  static const requestTimeout = Duration(seconds: 30);

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;
  final Future<void> Function() _initialize;
  final Future<String?> Function() _fetchToken;
  final Stream<String> Function() _tokenRefreshes;
  final bool _supported;
  final AppLogger _logger;

  /// The token a push to this device is addressed to, or null when there is
  /// none: a browser, a build without a Firebase config, no Google Play
  /// services, or no connection on first launch.
  Future<String?> token() async {
    if (!_supported) return null;
    try {
      await _initialize();
      // A sync waits on this, so it must end.
      final token = await _fetchToken().timeout(requestTimeout);
      _logger.log(
        token == null ? LogEvent.pushUnavailable : LogEvent.pushTokenObtained,
      );
      return token;
    } on Exception catch (error, stackTrace) {
      _logUnavailable(error, stackTrace);
      return null;
    }
  }

  /// Makes the sync step of one signed-in session, which registers this
  /// device's [token] for the account.
  ///
  /// It registers on its first run, and again only when the token has changed:
  /// repeating it would take pushes back from a device opened since (Q8).
  /// Throws `NetworkException` or `ServerException`, and then tries again on
  /// its next run.
  Future<void> Function() registration() {
    String? registered;
    return () async {
      final current = await token();
      if (current == null || current == registered) return;
      await _call('register_push_token', current);
      registered = current;
    };
  }

  /// Fires when FCM replaces this device's token, which the step of
  /// [registration] then has to register.
  Stream<void> watchTokenRefresh() async* {
    if (!_supported) return;
    try {
      await _initialize();
      yield* _tokenRefreshes().map((_) {}).handleError(_logUnavailable);
    } on Exception catch (error, stackTrace) {
      _logUnavailable(error, stackTrace);
    }
  }

  /// Stops pushes to this device for the signed-in account. Another device's
  /// registration stays (Q8).
  ///
  /// Throws `NetworkException` or `ServerException`.
  Future<void> unregister() async {
    final current = await token();
    if (current != null) await _call('remove_push_token', current);
  }

  Future<void> _call(String function, String token) => runSupabaseRequest(
    _connectivity,
    () => _client.rpc<void>(function, params: {'p_token': token}),
    timeout: requestTimeout,
  );

  void _logUnavailable(Object error, StackTrace stackTrace) => _logger.log(
    LogEvent.pushUnavailable,
    error: error,
    stackTrace: stackTrace,
  );
}
