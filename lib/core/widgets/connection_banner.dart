import 'package:chat_app/core/sync/sync_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The slim strip under an app bar while offline or catching up (Q58). Takes
/// no space otherwise.
class ConnectionBanner extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<SyncCubit>().state;
    if (status == SyncStatus.online) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final reconnecting = status == SyncStatus.reconnecting;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 28),
        color: theme.colorScheme.surfaceContainer,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (reconnecting) ...[
              SizedBox.square(
                dimension: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.colorScheme.secondary,
                  backgroundColor: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              reconnecting ? 'Reconnecting…' : 'No connection',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
