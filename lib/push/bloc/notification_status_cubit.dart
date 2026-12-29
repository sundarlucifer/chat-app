import 'dart:async';

import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Whether notifications are off for the app.
class NotificationStatusCubit extends Cubit<bool> {
  new(this._notifications) : super(false) {
    unawaited(refresh());
  }

  final NotificationRepository _notifications;

  Future<void> refresh() async {
    final off = await _notifications.areOff();
    if (!isClosed) emit(off);
  }

  Future<void> openSettings() => _notifications.openSettings();
}
