import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/data/supabase_request.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:clock/clock.dart';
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
    this._foregroundMessages = Stream<RemoteMessage>.empty,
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
    foregroundMessages: () => FirebaseMessaging.onMessage,
    // A browser build has no push (Q78).
    supported: !kIsWeb,
  );

  /// How long FCM may take to give the token. Well inside [requestTimeout],
  /// which log out allows for [unregister] as a whole, request included.
  static const tokenTimeout = Duration(seconds: 10);

  /// How long the server may go without answering.
  static const requestTimeout = Duration(seconds: 30);

  /// How long ago a push may have been sent to still be news (Q83).
  static const maxForegroundAge = Duration(minutes: 1);

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;
  final Future<void> Function() _initialize;
  final Future<String?> Function() _fetchToken;
  final Stream<String> Function() _tokenRefreshes;
  final Stream<RemoteMessage> Function() _foregroundMessages;
  final bool _supported;
  final AppLogger _logger;
  String? _loggedToken;

  /// How many times [unregister] has run, which ends the [registration] steps
  /// made before it.
  int _removals = 0;

  /// The token a push to this device is addressed to, or null when there is
  /// none: a browser, a build without a Firebase config, no Google Play
  /// services, or no connection on first launch.
  Future<String?> token() async {
    if (!_supported) return null;
    try {
      await _initialize();
      // Log out waits on this, so it must end.
      final token = await _fetchToken().timeout(tokenTimeout);
      if (token == null) {
        _logger.log(LogEvent.pushUnavailable);
      } else if (token != _loggedToken) {
        _logger.log(LogEvent.pushTokenObtained);
        _loggedToken = token;
      }
      return token;
    } on Exception catch (error, stackTrace) {
      _logUnavailable(error, stackTrace);
      return null;
    }
  }

  /// Makes the sync step of one signed-in session, which registers this
  /// device's [token] for the account.
  ///
  /// The step only starts the registration, so that a sync never waits on FCM.
  /// It registers once, and again only when the token has changed: repeating it
  /// would take pushes back from a device opened since (Q8). After a failure,
  /// the next run tries again. Once [unregister] has started, the step
  /// registers nothing more, so that log out isn't undone.
  Future<void> Function() registration() {
    final removalsBefore = _removals;
    String? registered;
    var running = false;
    var again = false;

    Future<void> register() async {
      running = true;
      try {
        do {
          again = false;
          final current = await token();
          if (_removals != removalsBefore) return;
          if (current == null || current == registered) continue;
          await _call('register_push_token', current);
          registered = current;
        } while (again);
      } on NetworkException {
        // Already reported to the connectivity repository.
      } on ServerException catch (error, stackTrace) {
        _logger.log(
          LogEvent.pushRegistrationFailed,
          error: error,
          stackTrace: stackTrace,
        );
      } finally {
        running = false;
      }
    }

    return () async {
      if (running) {
        again = true;
      } else {
        unawaited(register());
      }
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

  /// The pushes that arrive while the app is in the foreground, as FCM sees
  /// it (PRD 3.5). One sent more than [maxForegroundAge] ago is left out, as
  /// it was queued while this device was disconnected.
  Stream<IncomingPush> watchForegroundPushes() async* {
    if (!_supported) return;
    try {
      await _initialize();
      yield* _foregroundMessages()
          .expand((message) {
            final sent = message.sentTime;
            if (sent != null &&
                clock.now().difference(sent) > maxForegroundAge) {
              return const <IncomingPush>[];
            }
            return [?IncomingPush.tryParse(message.data)];
          })
          .handleError(_logUnavailable);
    } on Exception catch (error, stackTrace) {
      _logUnavailable(error, stackTrace);
    }
  }

  /// Stops pushes to this device for the signed-in account. Another device's
  /// registration stays (Q8).
  ///
  /// Throws `NetworkException` or `ServerException`.
  Future<void> unregister() async {
    _removals++;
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
