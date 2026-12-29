import 'package:chat_app/core/logging/app_logger.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// This device's side of Firebase Cloud Messaging. Android only.
class PushRepository {
  new({
    required this._initialize,
    required this._fetchToken,
    this._logger = const AppLogger(),
  });

  /// Reads the Firebase config that the Android build took from
  /// `google-services.json`.
  factory firebase() => PushRepository(
    initialize: Firebase.initializeApp,
    // The token API is deprecated for installation IDs, but FCM sends to
    // those are not known to work yet (decision on issue #38).
    // ignore: deprecated_member_use
    fetchToken: () => FirebaseMessaging.instance.getToken(),
  );

  final Future<void> Function() _initialize;
  final Future<String?> Function() _fetchToken;
  final AppLogger _logger;

  /// The token a push to this device is addressed to, or null when there is
  /// none: a build without a Firebase config, no Google Play services, or no
  /// connection on first launch.
  Future<String?> token() async {
    try {
      await _initialize();
      final token = await _fetchToken();
      _logger.log(
        token == null ? LogEvent.pushUnavailable : LogEvent.pushTokenObtained,
      );
      return token;
    } on Exception catch (error, stackTrace) {
      _logger.log(
        LogEvent.pushUnavailable,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}
