import 'dart:async';

import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/data/supabase_request.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/errors/network_exception.dart';
import 'package:chat_app/core/errors/server_exception.dart';
import 'package:chat_app/friends/data/found_user.dart';
import 'package:chat_app/friends/data/friend_action.dart';
import 'package:chat_app/friends/data/friend_lists.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Friends and friend requests on Supabase.
///
/// Methods throw [NetworkException] or [ServerException].
class FriendsRepository {
  new(this._client, this._connectivity, this._database);

  /// How long a request may go unanswered before it counts as offline.
  static const requestTimeout = Duration(seconds: 30);

  /// How long after the server refuses or closes the remote changes channel
  /// before it is joined again.
  static const rejoinDelay = Duration(seconds: 10);

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;
  final AppDatabase _database;

  static const _profile = 'id, username, display_name';

  /// Counts the actions cached, so that a fetch overtaken by one is redone.
  int _actions = 0;

  /// The running [refresh] of each account.
  final _refreshes = <String, Future<void>>{};

  /// Accounts whose running fetch must be repeated.
  final _outdated = <String>{};

  /// The cached lists of the signed-in account, and every later change to
  /// them. Null until [refresh] has succeeded once, and when signed out.
  Stream<FriendLists?> watchLists() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value(null);
    return _database
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _database.cachedFriends,
            _database.cachedFriendRequests,
            _database.friendsSyncs,
          },
        )
        .watch()
        .asyncMap((_) => _database.transaction(() => _readLists(userId)));
  }

  /// Fetches the friends and requests into the cache.
  ///
  /// A call during a fetch waits for it, and has it fetch once more so that
  /// the cache reflects anything that changed before the call.
  Future<void> refresh() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Future.error(const ServerException());
    final running = _refreshes[userId];
    if (running != null) {
      _outdated.add(userId);
      return running;
    }
    return _refreshes[userId] = _fetchUntilCurrent(userId);
  }

  Future<void> _fetchUntilCurrent(String userId) async {
    try {
      do {
        _outdated.remove(userId);
        await _fetch(userId);
      } while (_outdated.contains(userId));
    } finally {
      // The removed future is this one.
      unawaited(_refreshes.remove(userId));
    }
  }

  Future<void> _fetch(String userId) async {
    late List<Map<String, dynamic>> requests;
    late List<Map<String, dynamic>> friendships;
    final actions = _actions;
    await _run(() async {
      // Requests first: one accepted in between then shows up twice until
      // the next fetch, rather than not at all. No retries, so that with
      // no network the failure shows at once.
      requests = await _client
          .from('friend_requests')
          .select(
            'sender_id, recipient_id, created_at, '
            'sender:profiles!friend_requests_sender_id_fkey($_profile), '
            'recipient:profiles!friend_requests_recipient_id_fkey($_profile)',
          )
          .retry(enabled: false);
      friendships = await _client
          .from('friendships')
          .select(
            'lower_user_id, higher_user_id, '
            'lower:profiles!friendships_lower_user_id_fkey($_profile), '
            'higher:profiles!friendships_higher_user_id_fkey($_profile)',
          )
          .retry(enabled: false);
    });
    if (actions != _actions) {
      _outdated.add(userId);
      return;
    }
    await _database.transaction(() async {
      // A response that arrives after logout must not refill a wiped cache.
      if (_client.auth.currentUser?.id != userId) return;
      await _cache(userId, requests, friendships);
    });
  }

  /// An event when the server reports that the signed-in account's friends or
  /// requests changed, and each time the channel for those reports is joined,
  /// since changes may have been missed before it.
  ///
  /// A lost connection counts as offline; the client remakes it. A channel the
  /// server refuses or closes is replaced after [rejoinDelay], and does not
  /// count as offline.
  ///
  /// Connected while listened to, so cancel while the app is in the background:
  /// a join opens the connection (Q36). A new stream joins at once, also after
  /// a refused or closed channel.
  Stream<void> watchRemoteChanges() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const Stream.empty();
    // The current channel; what an earlier one reports is ignored.
    RealtimeChannel? channel;
    Timer? rejoin;
    late final StreamController<void> events;

    void join() {
      final joining = _client.channel(
        'friends:$userId',
        opts: const RealtimeChannelConfig(private: true),
      );
      channel = joining;

      void rejoinLater() {
        rejoin ??= Timer(rejoinDelay, () async {
          rejoin = null;
          channel = null;
          // Leave first: the next channel has the same topic.
          await _client.removeChannel(joining);
          if (!events.isClosed) join();
        });
      }

      joining
          .onBroadcast(
            event: 'friends_changed',
            callback: (_) {
              if (!events.isClosed) events.add(null);
            },
          )
          .subscribe((status, _) {
            if (events.isClosed || !identical(channel, joining)) return;
            switch (status) {
              case RealtimeSubscribeStatus.subscribed:
                rejoin?.cancel();
                rejoin = null;
                events.add(null);
              case RealtimeSubscribeStatus.channelError:
                if (_client.realtime.isConnected) {
                  rejoinLater();
                } else {
                  _connectivity.reportFailure(const NetworkException());
                }
              case RealtimeSubscribeStatus.timedOut:
                _connectivity.reportFailure(const NetworkException());
              case RealtimeSubscribeStatus.closed:
                rejoinLater();
            }
          });
    }

    events = StreamController<void>(
      onListen: join,
      onCancel: () async {
        rejoin?.cancel();
        final current = channel;
        channel = null;
        unawaited(events.close());
        if (current != null) await _client.removeChannel(current);
      },
    );
    return events.stream;
  }

  /// Sends, cancels, accepts or declines a friend request, and caches the
  /// outcome. Returns how [user] now relates to the signed-in account, or null
  /// if the request was no longer there. The lists then need a [refresh].
  Future<FriendRelation?> perform(FriendAction action, FriendUser user) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ServerException();
    final (function, parameter) = switch (action) {
      FriendAction.send => ('send_friend_request', 'p_recipient_id'),
      FriendAction.cancel => ('cancel_friend_request', 'p_recipient_id'),
      FriendAction.accept => ('accept_friend_request', 'p_sender_id'),
      FriendAction.decline => ('decline_friend_request', 'p_sender_id'),
    };
    final result = await _run(
      () => _client.rpc<String>(function, params: {parameter: user.id}),
    );
    final relation = switch (result) {
      'sent' || 'already_sent' => FriendRelation.outgoing,
      'friends' || 'already_friends' || 'accepted' => FriendRelation.friends,
      'cancelled' || 'declined' => FriendRelation.none,
      'request_gone' => null,
      _ => throw const ServerException(),
    };
    _actions++;
    await _database.transaction(() async {
      if (_client.auth.currentUser?.id != userId) return;
      await _cacheRelation(userId, user, relation);
    });
    return relation;
  }

  /// Ends the friendship with [user] and drops them from the cache. Succeeds if
  /// there was none left to end.
  Future<void> unfriend(FriendUser user) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const ServerException();
    final result = await _run(
      () => _client.rpc<String>('unfriend', params: {'p_user_id': user.id}),
    );
    if (result != 'unfriended' && result != 'not_friends') {
      throw const ServerException();
    }
    _actions++;
    await _database.transaction(() async {
      if (_client.auth.currentUser?.id != userId) return;
      await _uncacheFriend(userId, user);
    });
  }

  Future<void> _uncacheFriend(String ownerId, FriendUser user) =>
      (_database.delete(_database.cachedFriends)..where(
            (row) => row.ownerId.equals(ownerId) & row.userId.equals(user.id),
          ))
          .go();

  Future<void> _cacheRelation(
    String ownerId,
    FriendUser user,
    FriendRelation? relation,
  ) async {
    await (_database.delete(_database.cachedFriendRequests)..where(
          (row) => row.ownerId.equals(ownerId) & row.userId.equals(user.id),
        ))
        .go();
    // A gone request says nothing about the friendship.
    if (relation == null) return;
    await _uncacheFriend(ownerId, user);
    if (relation == FriendRelation.outgoing) {
      await _database
          .into(_database.cachedFriendRequests)
          .insert(
            CachedFriendRequestsCompanion.insert(
              ownerId: ownerId,
              userId: user.id,
              username: user.username,
              displayName: user.displayName,
              incoming: false,
              createdAtMicros: DateTime.now().microsecondsSinceEpoch,
            ),
          );
    } else if (relation == FriendRelation.friends) {
      await _database
          .into(_database.cachedFriends)
          .insert(
            CachedFriendsCompanion.insert(
              ownerId: ownerId,
              userId: user.id,
              username: user.username,
              displayName: user.displayName,
            ),
          );
    }
  }

  Future<void> _cache(
    String ownerId,
    List<Map<String, dynamic>> requests,
    List<Map<String, dynamic>> friendships,
  ) async {
    await (_database.delete(
      _database.cachedFriendRequests,
    )..where((row) => row.ownerId.equals(ownerId))).go();
    await (_database.delete(
      _database.cachedFriends,
    )..where((row) => row.ownerId.equals(ownerId))).go();
    await _database.batch((batch) {
      batch
        ..insertAll(_database.cachedFriendRequests, [
          for (final row in requests) _requestRow(ownerId, row),
        ])
        ..insertAll(_database.cachedFriends, [
          for (final row in friendships) _friendRow(ownerId, row),
        ]);
    });
    await _database
        .into(_database.friendsSyncs)
        .insertOnConflictUpdate(FriendsSyncsCompanion.insert(ownerId: ownerId));
  }

  CachedFriendRequestsCompanion _requestRow(
    String ownerId,
    Map<String, dynamic> row,
  ) {
    final incoming = row['recipient_id'] == ownerId;
    final other =
        row[incoming ? 'sender' : 'recipient'] as Map<String, dynamic>;
    return CachedFriendRequestsCompanion.insert(
      ownerId: ownerId,
      userId: other['id'] as String,
      username: other['username'] as String,
      displayName: other['display_name'] as String,
      incoming: incoming,
      createdAtMicros: DateTime.parse(row['created_at'] as String)
          .microsecondsSinceEpoch,
    );
  }

  CachedFriendsCompanion _friendRow(String ownerId, Map<String, dynamic> row) {
    final other =
        row[row['lower_user_id'] == ownerId ? 'higher' : 'lower']
            as Map<String, dynamic>;
    return CachedFriendsCompanion.insert(
      ownerId: ownerId,
      userId: other['id'] as String,
      username: other['username'] as String,
      displayName: other['display_name'] as String,
    );
  }

  Future<FriendLists?> _readLists(String ownerId) async {
    final sync = await (_database.select(
      _database.friendsSyncs,
    )..where((row) => row.ownerId.equals(ownerId))).getSingleOrNull();
    if (sync == null) return null;
    final requests =
        await (_database.select(_database.cachedFriendRequests)
              ..where((row) => row.ownerId.equals(ownerId))
              ..orderBy([(row) => OrderingTerm.desc(row.createdAtMicros)]))
            .get();
    final friends = await (_database.select(
      _database.cachedFriends,
    )..where((row) => row.ownerId.equals(ownerId))).get();

    List<FriendUser> requested({required bool incoming}) => [
      for (final row in requests)
        if (row.incoming == incoming)
          FriendUser(
            id: row.userId,
            username: row.username,
            displayName: row.displayName,
          ),
    ];

    return FriendLists(
      incoming: requested(incoming: true),
      outgoing: requested(incoming: false),
      // Sorted here because SQLite only ignores the case of ASCII letters.
      friends:
          [
            for (final row in friends)
              FriendUser(
                id: row.userId,
                username: row.username,
                displayName: row.displayName,
              ),
          ]..sort((a, b) {
            final byName = a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            );
            return byName != 0 ? byName : a.username.compareTo(b.username);
          }),
    );
  }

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
