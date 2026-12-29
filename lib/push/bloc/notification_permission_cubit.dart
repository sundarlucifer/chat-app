import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// How far the permission explanation has got.
enum PermissionAsk {
  waiting,

  /// The system prompt is up.
  asking,

  /// The screen can close.
  answered,
}

/// The two answers to the permission explanation (Q26).
class NotificationPermissionCubit extends Cubit<PermissionAsk> {
  new(this._notifications) : super(PermissionAsk.waiting);

  final NotificationRepository _notifications;

  Future<void> turnOn() async {
    if (state != PermissionAsk.waiting) return;
    emit(PermissionAsk.asking);
    // First, so that an app closed mid-prompt doesn't ask again.
    await _notifications.markExplained();
    await _notifications.requestPermission();
    if (!isClosed) emit(PermissionAsk.answered);
  }

  void notNow() {
    if (state == PermissionAsk.waiting) emit(PermissionAsk.answered);
  }
}
