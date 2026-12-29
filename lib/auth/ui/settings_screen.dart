import 'dart:async';

import 'package:chat_app/auth/bloc/logout_cubit.dart';
import 'package:chat_app/auth/bloc/settings_cubit.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/ui/log_out_button.dart';
import 'package:chat_app/chat/data/messages_repository.dart';
import 'package:chat_app/core/config/app_version.dart';
import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/theme/app_colors.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/centered_scroll_view.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:chat_app/core/widgets/loading_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The profile, with an editable display name, log out, and the app version
/// (Q9).
class SettingsScreen extends StatelessWidget {
  const new({this.notificationsRow, super.key});

  /// Below the profile: the push feature's row for notifications that are
  /// off, which takes no space otherwise.
  final Widget? notificationsRow;

  /// Puts the back arrow and title where the design has them.
  static const double _backInset = 12;
  static const double _leadingWidth = 60;
  static const double _backIconSize = 20;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final screen = Scaffold(
      appBar: AppBar(
        leadingWidth: _leadingWidth,
        leading: Padding(
          padding: const EdgeInsets.only(left: _backInset),
          child: BackButton(
            color: scheme.onSurfaceVariant,
            style: IconButton.styleFrom(iconSize: _backIconSize),
          ),
        ),
        titleSpacing: AppSpacing.screen / 3,
        title: const Text('Settings'),
        titleTextStyle: theme.textTheme.headlineMedium,
        shape: Border(bottom: BorderSide(color: scheme.surfaceContainer)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<SettingsCubit, SettingsState>(
                buildWhen: (previous, current) =>
                    previous.runtimeType != current.runtimeType,
                builder: (context, state) => switch (state) {
                  SettingsLoading() => const LoadingView(),
                  SettingsLoadFailed(:final kind) => CenteredScrollView(
                    child: FailureNotice(
                      kind: kind,
                      onRetry: () =>
                          unawaited(context.read<SettingsCubit>().retry()),
                    ),
                  ),
                  SettingsLoaded() => _ProfileView(footer: notificationsRow),
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: LogOutButton(),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screen / 2),
              child: Text(
                'Version $appVersion',
                style: theme.textTheme.bodySmall!.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => SettingsCubit(
            context.read<AuthRepository>(),
            context.read<ConnectivityRepository>(),
          ),
        ),
        BlocProvider(
          create: (context) => LogoutCubit(
            context.read<AuthRepository>(),
            context.read<MessagesRepository>(),
          ),
        ),
      ],
      // Leaving mid log out would dispose what shows Login at the end of it.
      child: BlocBuilder<LogoutCubit, LogoutState>(
        builder: (context, state) =>
            PopScope(canPop: state is! LoggingOut, child: screen),
      ),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const new({this.footer});

  final Widget? footer;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  /// The space above the display name.
  static const double _top = 16;

  late final SettingsCubit _cubit = context.read<SettingsCubit>();
  late final _name = TextEditingController(
    text: (_cubit.state as SettingsLoaded).profile.displayName,
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Keeps the field in step with the profile, without overwriting an edit.
  void _sync(SettingsLoaded previous, SettingsLoaded current) {
    final saved =
        previous.saving && !current.saving && current.saveError == null;
    final replaced =
        !current.saving &&
        previous.profile.displayName != current.profile.displayName &&
        _name.text == previous.profile.displayName;
    if (saved || replaced) _name.text = current.profile.displayName;
    if (saved) _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final offline =
        context.watch<ConnectivityCubit>().state == ConnectivityStatus.offline;
    var previous = _cubit.state as SettingsLoaded;
    return BlocConsumer<SettingsCubit, SettingsState>(
      listener: (context, state) {
        if (state is! SettingsLoaded) return;
        _sync(previous, state);
        previous = state;
      },
      builder: (context, state) {
        // The parent swaps this view out for any other state.
        if (state is! SettingsLoaded) return const SizedBox.shrink();
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            _top,
            AppSpacing.screen,
            AppSpacing.screen,
          ),
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([_name, _focus]),
              builder: (context, _) => AppTextField(
                label: 'Display name',
                controller: _name,
                focusNode: _focus,
                enabled: !offline,
                readOnly: state.saving,
                textInputAction: TextInputAction.done,
                // A failed save is not a fault in the name, so it doesn't
                // put the field in the error state.
                helperText: offline
                    ? 'Connect to the internet to change your name.'
                    : state.saveError?.message,
                helperIsError: !offline && state.saveError != null,
                errorText: !offline && state.invalidName
                    ? 'Enter 1–30 characters.'
                    : null,
                suffixIcon: _suffix(state, offline: offline),
                onChanged: _cubit.nameChanged,
                onSubmitted: (name) => unawaited(_cubit.save(name)),
              ),
            ),
            const SizedBox(height: AppSpacing.fieldGap),
            _ReadOnlyValue(
              label: 'Username',
              value: '@${state.profile.username}',
            ),
            const SizedBox(height: AppSpacing.fieldGap),
            _ReadOnlyValue(label: 'Email', value: _cubit.email),
            ?widget.footer,
          ],
        );
      },
    );
  }

  /// Save, or a spinner while saving. Nothing while there is no edit to make.
  Widget? _suffix(SettingsLoaded state, {required bool offline}) {
    if (offline) return null;
    if (state.saving) return const _SavingIndicator();
    final editing =
        _focus.hasFocus ||
        state.saveError != null ||
        _name.text != state.profile.displayName;
    if (!editing) return null;
    return _SaveButton(
      onPressed: state.invalidName
          ? null
          : () => unawaited(_cubit.save(_name.text)),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback? onPressed;

  static const double _fontSize = 14;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.screen / 8),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          textStyle: Theme.of(context).textTheme.labelLarge!
              .copyWith(fontSize: _fontSize),
          disabledForegroundColor: Theme.of(context)
              .extension<AppColors>()!
              .disabled,
        ),
        child: const Text('Save'),
      ),
    );
  }
}

class _SavingIndicator extends StatelessWidget {
  const new();

  static const double _size = 20;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.screen / 2),
      // Keeps the spinner its own size inside the field's suffix slot.
      child: Center(
        widthFactor: 1,
        child: SizedBox.square(
          dimension: _size,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            strokeAlign: CircularProgressIndicator.strokeAlignInside,
            backgroundColor: scheme.outline,
            semanticsLabel: 'Saving',
          ),
        ),
      ),
    );
  }
}

/// A labelled value that can't be edited.
class _ReadOnlyValue extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  /// Lines the text up with the text inside the field above.
  static const double _inset = 16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
