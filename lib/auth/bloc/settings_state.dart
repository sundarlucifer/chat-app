part of 'settings_cubit.dart';

sealed class SettingsState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Nothing is cached yet, and the first fetch is under way.
final class SettingsLoading extends SettingsState {
  const new();
}

/// Nothing is cached, and the fetch failed.
final class SettingsLoadFailed extends SettingsState {
  const new(this.kind);

  final AppErrorKind kind;

  @override
  List<Object?> get props => [kind];
}

/// The cached profile, and how editing its display name stands.
final class SettingsLoaded extends SettingsState {
  const new(
    this.profile, {
    this.saving = false,
    this.invalidName = false,
    this.saveError,
  });

  final Profile profile;
  final bool saving;
  final bool invalidName;

  /// Why the last save failed.
  final AppErrorKind? saveError;

  @override
  List<Object?> get props => [profile, saving, invalidName, saveError];
}
