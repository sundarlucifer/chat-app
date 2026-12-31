import 'dart:async';

import 'package:chat_app/auth/bloc/splash_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/widgets/app_logo.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Shown while the stored session is checked.
class SplashScreen extends StatelessWidget {
  const new({super.key});

  static const double _logoSize = 112;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocProvider(
      lazy: false,
      create: (context) {
        final cubit = SplashCubit(context.read<AuthRepository>());
        unawaited(cubit.check());
        return cubit;
      },
      child: BlocListener<SplashCubit, SplashState>(
        listener: (context, state) => switch (state) {
          SplashState.checking => null,
          SplashState.signedOut => context.go(AppRoutes.login),
          SplashState.unfinished => context.go(AppRoutes.accountDetails),
          SplashState.finished => context.go(AppRoutes.home),
        },
        child: Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppLogo(size: _logoSize),
                      const SizedBox(height: 20),
                      Text(
                        'Dusk Chat',
                        style: theme.textTheme.titleLarge!.copyWith(
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 32),
                    child: _Dots(),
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

class _Dots extends StatelessWidget {
  const new();

  static const double _size = 6;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Loading',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: _size,
        children: [
          for (final color in [
            scheme.outline,
            scheme.onSurfaceVariant,
            scheme.outline,
          ])
            DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: _size),
            ),
        ],
      ),
    );
  }
}
