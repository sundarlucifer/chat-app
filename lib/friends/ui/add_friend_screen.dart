import 'dart:async';

import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/username/username.dart';
import 'package:chat_app/core/widgets/app_button.dart';
import 'package:chat_app/core/widgets/app_text_field.dart';
import 'package:chat_app/core/widgets/failure_notice.dart';
import 'package:chat_app/core/widgets/lowercase_formatter.dart';
import 'package:chat_app/friends/bloc/add_friend_cubit.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:chat_app/friends/ui/widgets/found_user_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Finds a user by username, to add them as a friend (Q10).
class AddFriendScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AddFriendCubit(context.read<FriendsRepository>()),
      child: const _SearchForm(),
    );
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
                  AddFriendFound(:final user) => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.buttonTop),
                    child: FoundUserCard(user: user),
                  ),
                  AddFriendFailed(:final kind) => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.buttonTop),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FailureNotice(kind: kind, onRetry: _search),
                    ),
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
