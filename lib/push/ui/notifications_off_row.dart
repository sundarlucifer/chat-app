import 'dart:async';

import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/push/bloc/notification_status_cubit.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Settings' way to the system notification settings, there only while
/// notifications are off (PRD 3.5).
class NotificationsOffRow extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        NotificationStatusCubit(context.read<NotificationRepository>()),
    child: const _Row(),
  );
}

class _Row extends StatefulWidget {
  const new();

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NotificationStatusCubit>();
    // The user comes back from the system settings.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(cubit.refresh()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<NotificationStatusCubit>().state) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    const radius = BorderRadius.all(Radius.circular(AppRadii.input));
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Material(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () =>
              unawaited(context.read<NotificationStatusCubit>().openSettings()),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              spacing: 14,
              children: [
                const Icon(Icons.notifications_off_outlined, size: 22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notifications are off',
                        style: theme.textTheme.titleSmall!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Open system settings',
                        style: theme.textTheme.bodyMedium!.copyWith(
                          fontSize: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
