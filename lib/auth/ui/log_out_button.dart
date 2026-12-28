import 'dart:async';

import 'package:chat_app/auth/bloc/logout_cubit.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/widgets/destructive_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Settings' Log out button, with what follows from pressing it. Needs a
/// [LogoutCubit] above it.
class LogOutButton extends StatelessWidget {
  const new({super.key});

  static const double _height = 48;
  static const double _fontSize = 14;
  static const double _spinnerSize = 22;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return BlocConsumer<LogoutCubit, LogoutState>(
      listener: (context, state) => switch (state) {
        // The router only redirects by itself when a session expires.
        LoggedOut() => context.go(AppRoutes.login),
        final LogoutFailed failure => unawaited(_offerAnyway(context, failure)),
        final LogoutUnsent unsent => unawaited(
          _confirmUnsent(context, unsent.count),
        ),
        LogoutIdle() || LoggingOut() => null,
      },
      builder: (context, state) {
        final busy = state is LoggingOut || state is LoggedOut;
        return OutlinedButton(
          onPressed: busy
              ? null
              : () => unawaited(context.read<LogoutCubit>().logOut()),
          style: OutlinedButton.styleFrom(
            foregroundColor: scheme.error,
            side: BorderSide(color: scheme.outline, width: 1.5),
            shape: const StadiumBorder(),
            minimumSize: const Size.fromHeight(_height),
            textStyle: theme.textTheme.labelLarge!.copyWith(
              fontSize: _fontSize,
            ),
          ),
          child: busy
              ? SizedBox.square(
                  dimension: _spinnerSize,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    strokeAlign: CircularProgressIndicator.strokeAlignInside,
                    color: scheme.error,
                    backgroundColor: scheme.outline,
                    semanticsLabel: 'Logging out',
                  ),
                )
              : const Text('Log out'),
        );
      },
    );
  }

  Future<void> _confirmUnsent(BuildContext context, int count) async {
    final cubit = context.read<LogoutCubit>();
    final confirmed = await showDestructiveDialog(
      context,
      title: 'Log out?',
      message: count == 1
          ? "1 message won't be sent. Logging out removes it from this phone."
          : "$count messages won't be sent. Logging out removes them from "
                'this phone.',
      confirmLabel: 'Log out',
    );
    if (cubit.isClosed) return;
    if (confirmed) {
      await cubit.confirm();
    } else {
      cubit.cancel();
    }
  }

  Future<void> _offerAnyway(BuildContext context, LogoutFailed failure) async {
    final cubit = context.read<LogoutCubit>();
    final reason = switch (failure.kind) {
      AppErrorKind.network => 'No connection.',
      AppErrorKind.unexpected => 'Something went wrong.',
    };
    final confirmed = await showDestructiveDialog(
      context,
      title: "Couldn't log out",
      message: "$reason If you log out anyway, this phone's data is removed.",
      confirmLabel: 'Log out anyway',
      // There is no session left to stay logged in with.
      cancellable: !failure.signedOut,
    );
    if (cubit.isClosed) return;
    if (confirmed) {
      await cubit.logOutAnyway();
    } else {
      cubit.cancel();
    }
  }
}
