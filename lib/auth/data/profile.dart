import 'package:equatable/equatable.dart';

/// What other people see of an account (Q9).
class Profile extends Equatable {
  const new({required this.username, required this.displayName});

  /// Without the "@". Never changes.
  final String username;

  final String displayName;

  @override
  List<Object?> get props => [username, displayName];
}
