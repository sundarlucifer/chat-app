import 'package:flutter/services.dart';

/// Gives an Android notification the version that a lock screen hiding
/// sensitive content shows instead of it. `flutter_local_notifications` can't
/// set that.
class LockScreenVersion {
  const new();

  static const _channel = MethodChannel('chat_app/lock_screen_version');

  /// Posts the active notification [id] under [tag] again, silently, with a
  /// public version that reads only [publicTitle].
  ///
  /// Returns false, changing nothing, while that notification doesn't show
  /// [title] and [text], as it may not yet just after being posted.
  Future<bool> apply({
    required int id,
    required String tag,
    required String title,
    required String? text,
    required String publicTitle,
  }) async {
    final applied = await _channel.invokeMethod<bool>('apply', {
      'id': id,
      'tag': tag,
      'title': title,
      'text': text,
      'publicTitle': publicTitle,
    });
    return applied ?? false;
  }
}
