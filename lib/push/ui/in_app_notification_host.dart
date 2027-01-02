import 'dart:async';

import 'package:chat_app/push/bloc/in_app_notification_cubit.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:chat_app/push/ui/in_app_notification_card.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Floats the in-app notification of [notifications] over [child] (Q83),
/// without moving it, taking focus or keeping touches from the rest of it.
class InAppNotificationHost extends StatefulWidget {
  const new({
    required this.notifications,
    required this.onTap,
    required this.child,
    super.key,
  });

  final InAppNotificationCubit notifications;

  /// Opens what a notification is about.
  final ValueChanged<IncomingPush> onTap;

  final Widget child;

  @override
  State<InAppNotificationHost> createState() => _InAppNotificationHostState();
}

class _InAppNotificationHostState extends State<InAppNotificationHost>
    with TickerProviderStateMixin {
  /// Space above the card, below the status bar, and at its sides.
  static const _top = 8.0;
  static const _side = 12.0;

  /// How far up a slow drag has to go to dismiss.
  static const _dismissDistance = 24.0;

  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    reverseDuration: const Duration(milliseconds: 200),
  )..addStatusListener(_slid);
  late final CurvedAnimation _position = CurvedAnimation(
    parent: _slide,
    curve: Curves.easeOut,
    // Flipped, as it runs backwards: the card leaves with an ease-in.
    reverseCurve: Curves.easeIn.flipped,
  );
  late final AnimationController _springBack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
  )..addListener(_spring);
  late final AppLifecycleListener _lifecycle;

  /// What the card shows, which outlives the state while it slides away.
  InAppNotificationState? _shown;

  /// The finger that drives the card; others are ignored.
  int? _pointer;
  Offset _start = Offset.zero;
  VelocityTracker? _velocity;
  bool _dragged = false;
  double _drag = 0;
  double _springFrom = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // `inactive` still shows the app, as with the notification shade open.
      onHide: () => widget.notifications.appVisibilityChanged(false),
      onPause: () => widget.notifications.appVisibilityChanged(false),
      onShow: () => widget.notifications.appVisibilityChanged(true),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.notifications.timeoutChanged(
      !MediaQuery.accessibleNavigationOf(context),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _position.dispose();
    _slide.dispose();
    _springBack.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _changed(BuildContext context, InAppNotificationState state) {
    if (state.push == null) {
      _pointer = null;
      if (_still) {
        _slide.value = 0;
        setState(() => _shown = null);
      } else {
        _slide.reverse();
        setState(() {});
      }
      return;
    }
    unawaited(HapticFeedback.lightImpact());
    // A replacement stays in place, and only its content changes.
    final enters = _shown == null || _slide.status == AnimationStatus.reverse;
    if (enters) {
      _springBack.stop();
      _drag = 0;
      // Before `_shown` is set: starting over reports the slide as
      // dismissed, which clears it.
      if (_still) {
        _slide.value = 1;
      } else {
        _slide.forward(from: 0);
      }
    }
    setState(() => _shown = state);
  }

  void _slid(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _shown != null) {
      setState(() => _shown = null);
    }
  }

  void _spring() => setState(
    () =>
        _drag = _springFrom * (1 - Curves.easeOut.transform(_springBack.value)),
  );

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _start = event.position;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _dragged = false;
    _springBack.stop();
    widget.notifications.touch();
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _velocity!.addPosition(event.timeStamp, event.position);
    final moved = event.position - _start;
    if (moved.distance > kTouchSlop) _dragged = true;
    if (!_dragged) return;
    // Only follows upwards, and not a sideways drag.
    final up = moved.dy < 0 && moved.dy.abs() > moved.dx.abs();
    setState(() => _drag = up ? moved.dy : 0);
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    final push = widget.notifications.state.push;
    if (push == null) return;
    if (!_dragged) {
      widget.notifications.open();
      widget.onTap(push);
      return;
    }
    final flung =
        _velocity!.getVelocity().pixelsPerSecond.dy < -kMinFlingVelocity;
    if (_drag < 0 && (flung || _drag < -_dismissDistance)) {
      widget.notifications.dismiss();
    } else {
      _settle();
    }
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _settle();
  }

  /// Back into place, and on with the countdown.
  void _settle() {
    if (_still) {
      setState(() => _drag = 0);
    } else {
      _springFrom = _drag;
      _springBack.forward(from: 0);
    }
    widget.notifications.release();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final shown = _shown;
    final leaving = _slide.status == AnimationStatus.reverse;
    return BlocListener<InAppNotificationCubit, InAppNotificationState>(
      bloc: widget.notifications,
      listener: _changed,
      child: Stack(
        children: [
          widget.child,
          if (shown != null)
            Positioned(
              top: padding.top + _top,
              left: padding.left + _side,
              right: padding.right + _side,
              child: AnimatedBuilder(
                animation: _position,
                builder: (context, card) {
                  final away = 1 - _position.value;
                  return Transform.translate(
                    offset: Offset(0, _drag - away * (padding.top + _top)),
                    child: FractionalTranslation(
                      translation: Offset(0, -away),
                      child: card,
                    ),
                  );
                },
                child: IgnorePointer(
                  ignoring: leaving,
                  child: ExcludeSemantics(
                    excluding: leaving,
                    // A tap on it leaves the keyboard open.
                    child: TextFieldTapRegion(
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _down,
                        onPointerMove: _move,
                        onPointerUp: _up,
                        onPointerCancel: _cancel,
                        child: InAppNotificationCard(
                          push: shown.push!,
                          serial: shown.serial,
                          onTap: () {
                            widget.notifications.open();
                            widget.onTap(shown.push!);
                          },
                          onDismiss: widget.notifications.dismiss,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
