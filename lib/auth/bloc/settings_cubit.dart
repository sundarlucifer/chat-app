import 'dart:async';

import 'package:chat_app/auth/bloc/display_name.dart';
import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/auth/data/profile.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_status.dart';
import 'package:chat_app/core/errors/app_error_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'settings_state.dart';

/// Settings: the cached profile and the display-name edit.
class SettingsCubit extends Cubit<SettingsState> {
  new(this._auth, ConnectivityRepository connectivity)
    : super(const SettingsLoading()) {
    _profiles = _auth.watchProfile().listen(_onProfile);
    _statuses = connectivity.changes.listen(_onStatus);
    _onStatus(connectivity.status);
    unawaited(_refresh());
  }

  /// How often to try the server again while offline. Only a successful request
  /// ends the offline state, and nothing else here makes one.
  static const retryInterval = Duration(seconds: 10);

  final AuthRepository _auth;
  late final StreamSubscription<Profile?> _profiles;
  late final StreamSubscription<ConnectivityStatus> _statuses;
  Timer? _retryTimer;
  bool _refreshing = false;

  /// The signed-in address.
  String get email => _auth.signedInEmail ?? '';

  /// The user's "Try again" after a failed first load.
  Future<void> retry() async {
    if (state is! SettingsLoadFailed) return;
    emit(const SettingsLoading());
    await _refresh();
  }

  /// Validates as the user types (Q48), and drops the last save's error.
  void nameChanged(String name) {
    final current = state;
    if (current is! SettingsLoaded || current.saving) return;
    emit(
      SettingsLoaded(
        current.profile,
        invalidName: !DisplayName.isValid(name.trim()),
      ),
    );
  }

  Future<void> save(String name) async {
    final current = state;
    if (current is! SettingsLoaded || current.saving) return;
    final trimmed = name.trim();
    if (!DisplayName.isValid(trimmed)) {
      emit(SettingsLoaded(current.profile, invalidName: true));
      return;
    }
    emit(SettingsLoaded(current.profile, saving: true));
    try {
      await _auth.updateDisplayName(trimmed);
      _finishSave(displayName: trimmed);
    } on Object catch (error) {
      _finishSave(error: AppErrorKind.of(error));
    }
  }

  @override
  Future<void> close() async {
    _retryTimer?.cancel();
    await _profiles.cancel();
    await _statuses.cancel();
    await super.close();
  }

  void _finishSave({String? displayName, AppErrorKind? error}) {
    final current = state;
    if (isClosed || current is! SettingsLoaded) return;
    emit(
      SettingsLoaded(
        // The cache's stream may not have caught up with the save yet.
        displayName == null
            ? current.profile
            : Profile(
                username: current.profile.username,
                displayName: displayName,
              ),
        saveError: error,
      ),
    );
  }

  void _onProfile(Profile? profile) {
    // Null before the first fetch, and after a wipe.
    if (profile == null) return;
    final current = state;
    emit(
      current is SettingsLoaded
          ? SettingsLoaded(
              profile,
              saving: current.saving,
              invalidName: current.invalidName,
              saveError: current.saveError,
            )
          : SettingsLoaded(profile),
    );
  }

  void _onStatus(ConnectivityStatus status) {
    if (status == ConnectivityStatus.offline) {
      _retryTimer ??= Timer.periodic(
        retryInterval,
        (_) => unawaited(_refresh()),
      );
    } else {
      _retryTimer?.cancel();
      _retryTimer = null;
      // The save failed for want of a connection, which is back.
      final current = state;
      if (current is SettingsLoaded &&
          current.saveError == AppErrorKind.network) {
        emit(SettingsLoaded(current.profile, invalidName: current.invalidName));
      }
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await _auth.refreshProfile();
    } on Object catch (error) {
      // With a cached profile on screen, a failed refresh changes nothing.
      if (!isClosed && state is! SettingsLoaded) {
        emit(SettingsLoadFailed(AppErrorKind.of(error)));
      }
    } finally {
      _refreshing = false;
    }
  }
}
