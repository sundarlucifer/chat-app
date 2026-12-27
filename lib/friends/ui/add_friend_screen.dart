import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_cubit.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/username/username.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:chat_app/core/widgets/lowercase_formatter.dart';
import 'package:chat_app/friends/bloc/add_friend_cubit.dart';
import 'package:chat_app/friends/bloc/friend_actions_cubit.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/widgets/found_user_card.dart';
import 'package:chat_app/friends/ui/widgets/friend_action_notice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Finds a user by username, to add them as a friend (Q10).
class AddFriendScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              AddFriendCubit(context.read<FriendsRepository>()),
        ),
        BlocProvider(
          create: (context) =>
              FriendActionsCubit(context.read<FriendsRepository>()),
        ),
      ],
      child: BlocListener<FriendActionsCubit, FriendActionsState>(
        listenWhen: (previous, current) => previous.outcome != current.outcome,
        listener: _onOutcome,
        child: const _SearchForm(),
      ),
    );
  }

  void _onOutcome(BuildContext context, FriendActionsState state) {
    final search = context.read<AddFriendCubit>();
    switch (state.outcome) {
      case null:
        break;
      case FriendActionDone(:final user, :final relation):
        search.relationChanged(user.id, relation);
      case FriendRequestGone():
        showRequestGoneNotice(context);
        unawaited(search.reload());
      // Offline shows itself. A request can fail to connect without the app
      // going offline, which the notice below covers.
      case FriendActionFailed(kind: AppErrorKind.network)
          when context.read<ConnectivityCubit>().state ==
              ConnectivityStatus.offline:
        break;
      case FriendActionFailed(
        action: FriendAction.send,
        kind: AppErrorKind.unexpected,
        :final user,
      ):
        search.sendFailed(user.id);
      case FriendActionFailed(:final action, :final user, :final kind):
        final actions = context.read<FriendActionsCubit>();
        showFailedActionNotice(
          context,
          kind,
          onRetry: () => unawaited(actions.perform(action, user)),
        );
    }
  }
}

class _SearchForm extends StatefulWidget {
  const new();

  @override
  State<_SearchForm> createState() => _SearchFormState();
}

class _SearchFormState extends State<_SearchForm> {
  /// Puts the back arrow and title where the design has them.
  static const double _backInset = 12;
  static const double _leadingWidth = 60;
  static const double _backIconSize = 20;
  static const double _fieldTop = 16;

  final _username = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  void _search() {
    FocusScope.of(context).unfocus();
    unawaited(context.read<AddFriendCubit>().search(_username.text));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final offline =
        context.watch<ConnectivityCubit>().state == ConnectivityStatus.offline;

    return Scaffold(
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
        title: const Text('Add friend'),
        titleTextStyle: theme.textTheme.headlineMedium,
        shape: Border(bottom: BorderSide(color: scheme.surfaceContainer)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            _fieldTop,
            AppSpacing.screen,
            AppSpacing.screen,
          ),
          child: BlocBuilder<AddFriendCubit, AddFriendState>(
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Username',
                  controller: _username,
                  autofocus: true,
                  prefixText: '@',
                  hintText: 'username',
                  inputFormatters: const [
                    _LeadingAtFormatter(),
                    LowercaseFormatter(),
                  ],
                  errorText: state is AddFriendInvalid
                      ? invalidUsernameMessage
                      : null,
                  textInputAction: TextInputAction.search,
                  onChanged: context.read<AddFriendCubit>().queryChanged,
                  onSubmitted: (_) => _search(),
                ),
                switch (state) {
                  AddFriendIdle() => const _CenteredNote(
                    'Enter their exact username.',
                  ),
                  AddFriendTyping() => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.buttonTop),
                    child: AppButton.primary(
                      label: 'Search',
                      onPressed: _search,
                    ),
                  ),
                  AddFriendInvalid() => const SizedBox.shrink(),
                  AddFriendSearching() => const _Searching(),
                  AddFriendNotFound() => const _CenteredNote('No user found'),
                  // Nothing can be done offline, so say so instead.
                  AddFriendFound() when offline => _Failure(
                    kind: AppErrorKind.network,
                    onRetry: _search,
                  ),
                  AddFriendFound(:final user, :final sendFailed) => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.buttonTop),
                    child: _Result(user, sendFailed: sendFailed),
                  ),
                  AddFriendFailed(:final kind) => _Failure(
                    kind: kind,
                    onRetry: _search,
                  ),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const new(this.user, {required this.sendFailed});

  final FoundUser user;
  final bool sendFailed;

  @override
  Widget build(BuildContext context) {
    final running = context
        .watch<FriendActionsCubit>()
        .state
        .inProgress[user.id];
    return FoundUserCard(
      user: user,
      inProgress: running,
      // Not while it's being tried again.
      sendFailed: sendFailed && running == null,
      onAction: (action) => unawaited(
        context.read<FriendActionsCubit>().perform(
          action,
          FriendUser(
            id: user.id,
            username: user.username,
            displayName: user.displayName,
          ),
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const new({required this.kind, required this.onRetry});

  final AppErrorKind kind;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.buttonTop),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: FailureNotice(kind: kind, onRetry: onRetry),
    ),
  );
}

/// Space above the line or spinner that stands in for a result.
const double _resultTop = 48;

class _CenteredNote extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: _resultTop),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium!.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Searching extends StatelessWidget {
  const new();

  static const double _size = 32;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: _resultTop),
      child: Center(
        child: SizedBox.square(
          dimension: _size,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            strokeAlign: BorderSide.strokeAlignInside,
            color: scheme.secondary,
            backgroundColor: scheme.outline,
            semanticsLabel: 'Searching',
          ),
        ),
      ),
    );
  }
}

/// Drops a typed or pasted leading "@", which the field already shows (Q51).
class _LeadingAtFormatter extends TextInputFormatter {
  const new();

  static final _leading = RegExp('^@+');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceFirst(_leading, '');
    final removed = newValue.text.length - text.length;
    if (removed == 0) return newValue;
    final cursor = newValue.selection.end - removed;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor < 0 ? 0 : cursor),
    );
  }
}
