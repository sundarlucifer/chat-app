import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/data/supabase_request.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Friends and friend requests on Supabase.
///
/// Methods throw [NetworkException] or [ServerException].
class FriendsRepository {
  new(this._client, this._connectivity);

  /// How long a request may go unanswered before it counts as offline.
  static const requestTimeout = Duration(seconds: 30);

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;

  /// The account named exactly [username], or null if there is none.
  Future<FoundUser?> search(String username) async {
    final rows = await _run(
      () => _client.rpc<List<dynamic>>(
        'search_user',
        params: {'p_username': username},
      ),
    );
    // Always one row.
    final row = rows.single as Map<String, dynamic>;
    final relation = row['relation'] as String;
    if (relation == 'not_found') return null;
    return FoundUser(
      id: row['id'] as String,
      username: row['username'] as String,
      displayName: row['display_name'] as String,
      relation: FriendRelation.values.byName(relation),
    );
  }

  Future<T> _run<T>(Future<T> Function() request) =>
      runSupabaseRequest(_connectivity, request, timeout: requestTimeout);
}
