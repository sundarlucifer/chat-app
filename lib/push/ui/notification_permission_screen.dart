import 'dart:async';

import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:chat_app/core/widgets/centered_scroll_view.dart';
import 'package:chat_app/core/widgets/text_link.dart';
import 'package:chat_app/push/bloc/notification_permission_cubit.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Says what notifications are for, before the system asks (PRD 3.5).
class NotificationPermissionScreen extends StatelessWidget {
  const new({super.key});

  static const double _logoSize = 96;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocProvider(
      create: (context) =>
          NotificationPermissionCubit(context.read<NotificationRepository>()),
      child: BlocConsumer<NotificationPermissionCubit, PermissionAsk>(
        listener: (context, state) {
          if (state == PermissionAsk.answered) context.pop();
        },
        builder: (context, state) {
          final cubit = context.read<NotificationPermissionCubit>();
          final waiting = state == PermissionAsk.waiting;
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: CenteredScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppLogo(size: _logoSize),
                          const SizedBox(height: 32),
                          Text(
                            "Don't miss a message",
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Turn on notifications to hear about new messages '
                            'and friend requests.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall!.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.screen / 2,
                    ),
                    child: Column(
                      children: [
                        AppButton.primary(
                          label: 'Turn on',
                          onPressed: waiting
                              ? () => unawaited(cubit.turnOn())
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.fieldGap),
                        TextLink(
                          label: 'Not now',
                          alignment: Alignment.center,
                          onPressed: waiting ? cubit.notNow : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
