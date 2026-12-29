import 'dart:async';

import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/router/enclosing_route.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the permission explanation the first time Chats is on show, if the
/// device needs one (PRD 3.5).
class NotificationPermissionAsk extends StatefulWidget {
  const new({required this.onChats, required this.child, super.key});

  /// Whether [child] is showing the Chats tab.
  final bool onChats;

  final Widget child;

  @override
  State<NotificationPermissionAsk> createState() =>
      _NotificationPermissionAskState();
}

class _NotificationPermissionAskState extends State<NotificationPermissionAsk> {
  bool _onTop = false;
  bool _busy = false;

  bool get _onShow => widget.onChats && _onTop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Both, because this sits in the shell's navigator, under the root one.
    final current = ModalRoute.isCurrentOf(context) ?? true;
    _onTop = EnclosingRoute.isCurrentOf(context) && current;
    unawaited(_ask());
  }

  @override
  void didUpdateWidget(NotificationPermissionAsk oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_ask());
  }

  Future<void> _ask() async {
    if (_busy || !_onShow) return;
    _busy = true;
    final notifications = context.read<NotificationRepository>();
    // The user may have moved on while the device was asked.
    if (await notifications.shouldExplain() && mounted && _onShow) {
      await context.push<void>(AppRoutes.notificationPermission);
      // However the screen was closed, that was the one ask (Q64).
      await notifications.markExplained();
    }
    _busy = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
