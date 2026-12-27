import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Syncs for as long as [child] is mounted, pausing while the app is hidden.
class SyncScope extends StatefulWidget {
  const new({required this.create, required this.child, super.key});

  final SyncCubit Function(BuildContext context) create;
  final Widget child;

  @override
  State<SyncScope> createState() => _SyncScopeState();
}

class _SyncScopeState extends State<SyncScope> {
  late final SyncCubit _sync = widget.create(context);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _sync.pause,
      onShow: _sync.resume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // Nothing to wait for: the widget is gone either way.
    // ignore: discarded_futures
    _sync.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocProvider.value(value: _sync, child: widget.child);
}
