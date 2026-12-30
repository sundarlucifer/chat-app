import 'dart:async';
import 'dart:math';

import 'package:chat_app/chat/data/chat_history.dart';
import 'package:chat_app/chat/data/chat_message.dart';
import 'package:chat_app/chat/data/chat_summary.dart';
import 'package:chat_app/chat/data/conversation_id.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/data/private_broadcast.dart';
import 'package:chat_app/core/data/supabase_request.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// The only reader and writer of message bodies, so that how they are stored
/// can change in one place (Q61).
class MessagesRepository {
  new(this._client, this._connectivity, this._database);

  /// How long a request may go unanswered before it counts as offline.
  static const requestTimeout = Duration(seconds: 30);

  /// How long after the server refuses or closes the remote changes channel
  /// before it is joined again.
  static const rejoinDelay = Duration(seconds: 10);

  /// How many rows one catch-up request asks for (Q22).
  static const pageSize = 50;

  static const _messageColumns =
      'id, conversation_id, sender_id, seq, body, created_at';

  /// The most code points a body may have, as on the server.
  static const maxBodyLength = 4000;

  /// The only rejections that no retry can change (Q31): not friends, and an
  /// invalid body.
  static const _permanentCodes = {'CH001', 'CH002'};

  /// PostgREST's codes for an access token it no longer accepts.
  static const _expiredTokenCodes = {'PGRST301', 'PGRST303'};

  final SupabaseClient _client;
  final ConnectivityRepository _connectivity;
  final AppDatabase _database;

  /// The running send loop of each chat, by account and conversation ID.
  final _sending = <(String, String), Future<void>>{};

  /// Chats whose running loop must go round once more.
  final _again = <(String, String)>{};

  /// The running [refresh] of each account.
  final _refreshes = <String, Future<void>>{};

  /// Accounts whose running refresh must go round once more.
  final _outdated = <String>{};

  /// The sequence number each running [markRead] sends, by account and
  /// conversation ID.
  final _marking = <(String, String), int>{};

  /// The signed-in account's chats that have a message, the newest first, and
  /// every later change to them. Null while none is cached and no [refresh]
  /// has ever finished, so the account may have chats not fetched yet.
  Stream<List<ChatSummary>?> watchChats() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value(const []);
    // Only a trigger, as in watchMessages.
    return _database
        .customSelect(
          'SELECT 1 AS chats',
          readsFrom: {
            _database.conversations,
            _database.messages,
            _database.outboxMessages,
            _database.chatsSyncs,
          },
        )
        .watch()
        .asyncMap((_) => _database.transaction(() => _readChats(userId)));
  }

  /// The ID of the signed-in account's chat with [peerId], or null without a
  /// session.
  String? conversationIdWith(String peerId) {
    final userId = _client.auth.currentUser?.id;
    return userId == null ? null : conversationId(userId, peerId);
  }

  /// The cached display name and username of [peerId], a friend or not, each
  /// null if not cached.
  Stream<({String? name, String? username})> watchPeer(String peerId) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value((name: null, username: null));
    final chatId = conversationId(userId, peerId);
    final query = _database.select(_database.conversations)
      ..where((row) => row.ownerId.equals(userId) & row.id.equals(chatId));
    return query
        .watchSingleOrNull()
        .map((row) => (name: row?.peerName, username: row?.peerUsername))
        .distinct();
  }

  /// How far [peerId] has read the signed-in account's chat with them, as
  /// last fetched, and every later change to it. 0 if nothing.
  Stream<int> watchPeerReadSeq(String peerId) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value(0);
    final chatId = conversationId(userId, peerId);
    final query = _database.select(_database.conversations)
      ..where((row) => row.ownerId.equals(userId) & row.id.equals(chatId));
    return query
        .watchSingleOrNull()
        .map((row) => row?.peerReadSeq ?? 0)
        .distinct();
  }

  /// The signed-in account's chat with [peerId], and every later change to it:
  /// the sent messages in the server's order, then the unsent ones in the
  /// order they were written. Sent messages with others not yet fetched above
  /// them are left out until [loadOlder] has reached them.
  Stream<List<ChatMessage>> watchMessages(String peerId) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Stream.value(const []);
    final chatId = conversationId(userId, peerId);
    // Only a trigger for the read below. Drift shares a watched query by its
    // SQL and variables, not by readsFrom, so each one needs its own text.
    return _database
        .customSelect(
          'SELECT 1 AS messages',
          readsFrom: {
            _database.conversations,
            _database.messages,
            _database.outboxMessages,
          },
        )
        .watch()
        .asyncMap((_) => _database.transaction(() => _read(userId, chatId)));
  }

  /// How much of the chat with [peerId] is cached, and every later change.
  Stream<ChatHistory> watchHistory(String peerId) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      return Stream.value(const ChatHistory(fetched: false, hasOlder: false));
    }
    final chatId = conversationId(userId, peerId);
    // Only a trigger, as in watchMessages.
    return _database
        .customSelect(
          'SELECT 1 AS history',
          readsFrom: {
            _database.conversations,
            _database.messages,
            _database.outboxMessages,
            _database.chatsSyncs,
          },
        )
        .watch()
        .asyncMap(
          (_) => _database.transaction(() => _readHistory(userId, chatId)),
        )
        .distinct();
  }

  /// Fetches the [pageSize] messages before the ones the chat with [peerId]
  /// shows. Does nothing if there are none, or if the chat has not been
  /// fetched.
  ///
  /// Throws `NetworkException` or `ServerException`.
  Future<void> loadOlder(String peerId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    final chatId = conversationId(userId, peerId);
    final oldest = await _database.transaction(
      () => _oldestInBlock(userId, chatId),
    );
    if (oldest == null || oldest <= 1) return;
    final rows = await _run(
      () => _client
          .from('messages')
          .select(_messageColumns)
          .eq('conversation_id', chatId)
          .lt('seq', oldest)
          .order('seq', ascending: false)
          .limit(pageSize)
          .retry(enabled: false),
    );
    await _database.transaction(() async {
      for (final row in rows) {
        await _store(userId, row);
      }
    });
  }

  /// Queues [body] for [peerId] and starts sending, without waiting for it.
  /// [peerName] and [peerUsername] name a chat that this is the first message
  /// of.
  ///
  /// The body is trimmed, and an empty one is ignored. Throws [ArgumentError]
  /// over [maxBodyLength] and [StateError] when signed out.
  Future<void> send(
    String peerId,
    String body, {
    String? peerName,
    String? peerUsername,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Signed out');
    final text = _clean(body);
    if (text.isEmpty) return;
    if (text.runes.length > maxBodyLength) {
      // Without the value, which would put the message in a log.
      throw ArgumentError('Body over $maxBodyLength code points');
    }
    final chatId = conversationId(userId, peerId);
    await _database.transaction(() async {
      await _database
          .into(_database.conversations)
          .insert(
            ConversationsCompanion.insert(
              ownerId: userId,
              id: chatId,
              peerId: peerId,
              peerName: Value(peerName),
              peerUsername: Value(peerUsername),
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await _database
          .into(_database.outboxMessages)
          .insert(
            OutboxMessagesCompanion.insert(
              ownerId: userId,
              id: const Uuid().v4(),
              conversationId: chatId,
              body: text,
              createdAtMicros: clock.now().microsecondsSinceEpoch,
            ),
          );
    });
    unawaited(flush());
  }

  /// Sends the signed-in account's queued messages: one at a time in each chat,
  /// oldest first, until the chat is empty or an attempt may succeed later.
  ///
  /// A call during a send waits for it, and has the chat tried once more, so
  /// that nothing queued or reconnected before the call is left waiting.
  Future<void> flush() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    final outbox = _database.outboxMessages;
    final query = _database.selectOnly(outbox, distinct: true)
      ..addColumns([outbox.conversationId])
      ..where(outbox.ownerId.equals(userId) & outbox.failed.not());
    final chats = await query
        .map((row) => row.read(outbox.conversationId)!)
        .get();
    await Future.wait([for (final chat in chats) _flushChat((userId, chat))]);
  }

  /// Moves the signed-in account's read pointer in the chat with [peerId] up to
  /// [seq]. Does nothing unless that raises it. A failure is dropped without
  /// queuing anything, for a later call to send again (Q66).
  Future<void> markRead(String peerId, int seq) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    final chatId = conversationId(userId, peerId);
    final cached = await _cachedChat(userId, chatId);
    final key = (userId, chatId);
    if (cached == null || seq <= max(cached.readSeq, _marking[key] ?? 0)) {
      return;
    }
    _marking[key] = seq;
    try {
      final pointer = await _run(
        () => _client
            .rpc<int>(
              'mark_read',
              params: {'p_conversation_id': chatId, 'p_seq': seq},
            )
            .retry(enabled: false),
      );
      await _saveReadPointer(userId, chatId, pointer);
    } on Exception {
      // The next trigger sends it again.
    } finally {
      if (_marking[key] == seq) _marking.remove(key);
    }
  }

  /// Downloads the signed-in account's messages that are new on the server: the
  /// latest [pageSize] of a chat not fetched before, and everything since the
  /// last fetch of any other, leaving no gap. A chat not fetched before that
  /// has messages sent from here is fetched from the oldest of them, if that is
  /// further back.
  ///
  /// Throws `NetworkException` or `ServerException`. What was fetched before
  /// that is kept, and the next call carries on from there.
  /// A call while one is running for the same account waits for it, and has
  /// everything checked once more.
  Future<void> refresh() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return Future.value();
    final running = _refreshes[userId];
    if (running != null) {
      _outdated.add(userId);
      return running;
    }
    return _refreshes[userId] = _fetchUntilCurrent(userId);
  }

  /// Emits when the realtime channel is joined, and then on each new message
  /// of the signed-in account. Call [refresh] on each event.
  ///
  /// The channel is kept as `watchPrivateBroadcast` describes. Cancelling
  /// leaves it.
  Stream<void> watchRemoteChanges() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const Stream.empty();
    return watchPrivateBroadcast(
      _client,
      _connectivity,
      topic: 'messages:$userId',
      event: 'messages_changed',
      rejoinDelay: rejoinDelay,
    );
  }

  /// How many of the signed-in account's messages have not been sent, failed
  /// ones included.
  Future<int> unsentCount() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return 0;
    final outbox = _database.outboxMessages;
    final count = outbox.id.count();
    final query = _database.selectOnly(outbox)
      ..addColumns([count])
      ..where(outbox.ownerId.equals(userId));
    return await query.map((row) => row.read(count)!).getSingle();
  }

  /// Drops an unsent message. One already on its way may still arrive.
  Future<void> discard(String messageId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await _delete(userId, messageId);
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
    String? after;
    while (_client.auth.currentUser?.id == userId) {
      var query = _client
          .from('conversations')
          .select(
            'id, lower_user_id, higher_user_id, last_seq, unread_count, '
            'lower:profiles!conversations_lower_user_id_fkey'
            '(username, display_name), '
            'higher:profiles!conversations_higher_user_id_fkey'
            '(username, display_name), '
            'read_pointers(user_id, last_read_seq)',
          );
      if (after != null) query = query.gt('id', after);
      final page = await _run(
        () => query
            .order('id', ascending: true)
            .limit(pageSize)
            .retry(enabled: false),
      );
      for (final chat in page) {
        await _catchUp(userId, chat);
      }
      if (page.length < pageSize) return await _markSynced(userId);
      after = page.last['id'] as String;
    }
  }

  Future<ChatHistory> _readHistory(String userId, String chatId) async {
    var fetched = ((await _cachedChat(userId, chatId))?.syncedSeq ?? 0) > 0;
    // With nothing cached, a finished refresh is enough: it found no messages
    // to fetch. The chat may still have a row, left by a discarded first one.
    if (!fetched && await _newest(userId, chatId) == null) {
      final query = _database.select(_database.chatsSyncs)
        ..where((row) => row.ownerId.equals(userId));
      fetched = await query.getSingleOrNull() != null;
    }
    final oldest = await _oldestInBlock(userId, chatId);
    return ChatHistory(
      fetched: fetched,
      hasOlder: oldest != null && oldest > 1,
    );
  }

  Future<ConversationRow?> _cachedChat(String userId, String chatId) =>
      (_database.select(
            _database.conversations,
          )..where((row) => row.ownerId.equals(userId) & row.id.equals(chatId)))
          .getSingleOrNull();

  /// The sequence number of the oldest message of the newest block, or null if
  /// the chat has not been fetched. The block is what is cached without a gap
  /// downwards from how far the chat has been fetched. A message sent from
  /// here may be cached further down, on its own.
  Future<int?> _oldestInBlock(String userId, String chatId) async {
    final synced = (await _cachedChat(userId, chatId))?.syncedSeq ?? 0;
    if (synced == 0) return null;
    final messages = _database.messages;
    final query = _database.selectOnly(messages)
      ..addColumns([messages.seq])
      ..where(
        messages.ownerId.equals(userId) &
            messages.conversationId.equals(chatId) &
            messages.seq.isSmallerOrEqualValue(synced),
      )
      ..orderBy([OrderingTerm.desc(messages.seq)]);
    var oldest = synced + 1;
    for (final seq in await query.map((row) => row.read(messages.seq)!).get()) {
      if (seq != oldest - 1) break;
      oldest = seq;
    }
    return oldest;
  }

  Future<void> _markSynced(String userId) => _database.transaction(() async {
    if (_client.auth.currentUser?.id != userId) return;
    final query = _database.select(_database.chatsSyncs)
      ..where((row) => row.ownerId.equals(userId));
    // Writing only what changes, as every write has watchChats read again.
    if (await query.getSingleOrNull() != null) return;
    await _database
        .into(_database.chatsSyncs)
        .insert(ChatsSyncsCompanion.insert(ownerId: userId));
  });

  /// Fetches what is new in [chat], a row of `conversations`.
  Future<void> _catchUp(String userId, Map<String, dynamic> chat) async {
    final chatId = chat['id'] as String;
    final lastSeq = chat['last_seq'] as int;
    final isLower = chat['lower_user_id'] == userId;
    final peerId = chat[isLower ? 'higher_user_id' : 'lower_user_id'] as String;
    final profile = chat[isLower ? 'higher' : 'lower'] as Map<String, dynamic>?;
    final peerName = profile?['display_name'] as String?;
    final peerUsername = profile?['username'] as String?;
    final unreadCount = chat['unread_count'] as int;
    // Both participants' pointers come with the chat; no row is nothing read.
    final peerReadSeq =
        (chat['read_pointers'] as List<dynamic>)
                .cast<Map<String, dynamic>>()
                .where((pointer) => pointer['user_id'] == peerId)
                .firstOrNull?['last_read_seq']
            as int? ??
        0;
    var synced = await _database.transaction(() async {
      if (_client.auth.currentUser?.id != userId) return null;
      final syncedSeq = await _saveChat(
        userId,
        chatId,
        peerId,
        peerName,
        peerUsername,
        unreadCount,
        peerReadSeq,
      );
      if (syncedSeq > 0) return syncedSeq;
      // Nothing fetched yet: the newest page, older ones being history. A
      // message sent from here may be cached below that page, and everything
      // above it is new too.
      final messages = _database.messages;
      final lowest = messages.seq.min();
      final query = _database.selectOnly(messages)
        ..addColumns([lowest])
        ..where(
          messages.ownerId.equals(userId) &
              messages.conversationId.equals(chatId),
        );
      final sent = await query.map((row) => row.read(lowest)).getSingle();
      final beforeNewestPage = max(0, lastSeq - pageSize);
      return min(sent ?? beforeNewestPage, beforeNewestPage);
    });

    while (synced != null && synced < lastSeq) {
      final since = synced;
      final rows = await _run(
        () => _client
            .from('messages')
            .select(_messageColumns)
            .eq('conversation_id', chatId)
            .gt('seq', since)
            .order('seq', ascending: true)
            .limit(pageSize)
            .retry(enabled: false),
      );
      if (rows.isEmpty) return;
      synced = rows.map((row) => row['seq'] as int).reduce(max);
      final upTo = synced;
      // Together, so that the mark never passes a message not stored.
      await _database.transaction(() async {
        if (_client.auth.currentUser?.id != userId) return;
        for (final row in rows) {
          await _store(userId, row);
        }
        await (_database.update(_database.conversations)..where(
              (row) => row.ownerId.equals(userId) & row.id.equals(chatId),
            ))
            .write(ConversationsCompanion(syncedSeq: Value(upTo)));
      });
    }
  }

  /// Caches the chat, writing only if it is new or has a new name, username,
  /// unread count or read pointer of the partner, and returns how far it has
  /// been fetched.
  Future<int> _saveChat(
    String userId,
    String chatId,
    String peerId,
    String? peerName,
    String? peerUsername,
    int unreadCount,
    int peerReadSeq,
  ) async {
    final chats = _database.conversations;
    Expression<bool> isChat($ConversationsTable row) =>
        row.ownerId.equals(userId) & row.id.equals(chatId);
    final cached = await (_database.select(
      chats,
    )..where(isChat)).getSingleOrNull();
    if (cached == null) {
      await _database
          .into(chats)
          .insert(
            ConversationsCompanion.insert(
              ownerId: userId,
              id: chatId,
              peerId: peerId,
              peerName: Value(peerName),
              peerUsername: Value(peerUsername),
              unreadCount: Value(unreadCount),
              peerReadSeq: Value(peerReadSeq),
            ),
          );
      return 0;
    }
    final renamed = peerName != null && peerName != cached.peerName;
    final newUsername =
        peerUsername != null && peerUsername != cached.peerUsername;
    // A pointer only advances, so an answer overtaken by a later one can't
    // lower it.
    final read = peerReadSeq > cached.peerReadSeq;
    if (renamed || newUsername || read || unreadCount != cached.unreadCount) {
      await (_database.update(chats)..where(isChat)).write(
        ConversationsCompanion(
          peerName: renamed ? Value(peerName) : const Value.absent(),
          peerUsername: newUsername
              ? Value(peerUsername)
              : const Value.absent(),
          unreadCount: Value(unreadCount),
          peerReadSeq: read ? Value(peerReadSeq) : const Value.absent(),
        ),
      );
    }
    return cached.syncedSeq;
  }

  /// Records the [pointer] the server answered with, and recounts what is
  /// cached above it, without waiting for the next catch-up.
  Future<void> _saveReadPointer(String userId, String chatId, int pointer) =>
      _database.transaction(() async {
        if (_client.auth.currentUser?.id != userId) return;
        final cached = await _cachedChat(userId, chatId);
        if (cached == null || pointer <= cached.readSeq) return;
        final messages = _database.messages;
        final count = messages.id.count();
        final query = _database.selectOnly(messages)
          ..addColumns([count])
          ..where(
            messages.ownerId.equals(userId) &
                messages.conversationId.equals(chatId) &
                messages.senderId.equals(userId).not() &
                messages.seq.isBiggerThanValue(pointer),
          );
        final unread = await query.map((row) => row.read(count)!).getSingle();
        await (_database.update(_database.conversations)..where(
              (row) => row.ownerId.equals(userId) & row.id.equals(chatId),
            ))
            .write(
              ConversationsCompanion(
                readSeq: Value(pointer),
                unreadCount: Value(unread),
              ),
            );
      });

  Future<T> _run<T>(Future<T> Function() request) =>
      runSupabaseRequest(_connectivity, request, timeout: requestTimeout);

  Future<void> _flushChat((String, String) chat) {
    final running = _sending[chat];
    if (running != null) {
      _again.add(chat);
      return running;
    }
    return _sending[chat] = _sendUntilDone(chat);
  }

  Future<void> _sendUntilDone((String, String) chat) async {
    try {
      do {
        _again.remove(chat);
        await _sendQueued(chat.$1, chat.$2);
      } while (_again.contains(chat));
    } finally {
      // The removed future is this one.
      unawaited(_sending.remove(chat));
    }
  }

  Future<void> _sendQueued(String userId, String chatId) async {
    while (_client.auth.currentUser?.id == userId) {
      final next = await _oldestPending(userId, chatId);
      if (next == null) return;
      final (entry, peerId) = next;
      final Map<String, dynamic>? row;
      try {
        row = await _post(entry, peerId);
      } on Exception {
        // No network, a timeout, a server error or an answer that cannot be
        // read: it stays queued, and so does everything written after it.
        return;
      }
      if (row == null) {
        await _markFailed(userId, entry.id);
      } else {
        await _store(userId, row);
      }
    }
  }

  Future<(OutboxRow, String)?> _oldestPending(
    String userId,
    String chatId,
  ) async {
    final outbox = _database.outboxMessages;
    final chats = _database.conversations;
    final query =
        _database.select(outbox).join([
            innerJoin(
              chats,
              chats.ownerId.equalsExp(outbox.ownerId) &
                  chats.id.equalsExp(outbox.conversationId),
            ),
          ])
          ..where(
            outbox.ownerId.equals(userId) &
                outbox.conversationId.equals(chatId) &
                outbox.failed.not(),
          )
          ..orderBy([OrderingTerm.asc(outbox.position)])
          ..limit(1);
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return (row.readTable(outbox), row.readTable(chats).peerId);
  }

  /// The stored message, or null if the server rejected it for good.
  Future<Map<String, dynamic>?> _post(OutboxRow entry, String peerId) {
    Future<Map<String, dynamic>> call() => _client.rpc<Map<String, dynamic>>(
      'send_message',
      params: {
        'p_id': entry.id,
        'p_conversation_id': entry.conversationId,
        'p_recipient_id': peerId,
        'p_body': entry.body,
      },
    );

    return runSupabaseRequest(_connectivity, () async {
      try {
        try {
          return await call();
        } on PostgrestException catch (error) {
          if (!_expiredTokenCodes.contains(error.code)) rethrow;
          // A rejected refresh ends the session, and keeps the outbox.
          await _client.auth.refreshSession();
          return await call();
        }
      } on PostgrestException catch (error) {
        if (_permanentCodes.contains(error.code)) return null;
        rethrow;
      }
    }, timeout: requestTimeout);
  }

  Future<void> _store(String userId, Map<String, dynamic> row) =>
      _database.transaction(() async {
        // A response that arrives after logout must not refill a wiped cache.
        if (_client.auth.currentUser?.id != userId) return;
        final id = row['id'] as String;
        await _database
            .into(_database.messages)
            .insertOnConflictUpdate(
              MessagesCompanion.insert(
                ownerId: userId,
                id: id,
                conversationId: row['conversation_id'] as String,
                senderId: row['sender_id'] as String,
                seq: row['seq'] as int,
                body: row['body'] as String,
                createdAtMicros: DateTime.parse(row['created_at'] as String)
                    .microsecondsSinceEpoch,
              ),
            );
        await _delete(userId, id);
      });

  Future<void> _markFailed(String userId, String messageId) =>
      (_database.update(_database.outboxMessages)..where(
            (row) => row.ownerId.equals(userId) & row.id.equals(messageId),
          ))
          .write(const OutboxMessagesCompanion(failed: Value(true)));

  Future<void> _delete(String userId, String messageId) =>
      (_database.delete(_database.outboxMessages)..where(
            (row) => row.ownerId.equals(userId) & row.id.equals(messageId),
          ))
          .go();

  Future<List<ChatSummary>?> _readChats(String userId) async {
    final chats = await (_database.select(
      _database.conversations,
    )..where((row) => row.ownerId.equals(userId))).get();
    final summaries = <ChatSummary>[];
    for (final chat in chats) {
      final last = await _newest(userId, chat.id);
      if (last == null) continue;
      summaries.add(
        ChatSummary(
          peerId: chat.peerId,
          peerName: chat.peerName,
          lastMessage: last,
          unreadCount: chat.unreadCount,
        ),
      );
    }
    if (summaries.isEmpty) {
      final synced = await (_database.select(
        _database.chatsSyncs,
      )..where((row) => row.ownerId.equals(userId))).getSingleOrNull();
      if (synced == null) return null;
    }
    return summaries..sort(
      (a, b) => b.lastMessage.createdAt.compareTo(a.lastMessage.createdAt),
    );
  }

  /// The message a chat is listed by. A queued one will follow every stored
  /// one, whatever this device's clock says. A failed one never will, so it
  /// counts only if it was written after the newest stored one.
  Future<ChatMessage?> _newest(String userId, String chatId) async {
    final sent =
        await (_database.select(_database.messages)
              ..where(
                (row) =>
                    row.ownerId.equals(userId) &
                    row.conversationId.equals(chatId),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.seq)])
              ..limit(1))
            .getSingleOrNull();
    final queued =
        await (_database.select(_database.outboxMessages)
              ..where(
                (row) =>
                    row.ownerId.equals(userId) &
                    row.conversationId.equals(chatId),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.position)])
              ..limit(1))
            .getSingleOrNull();
    final stale =
        queued != null &&
        sent != null &&
        queued.failed &&
        queued.createdAtMicros < sent.createdAtMicros;
    if (queued != null && !stale) return _queuedMessage(userId, queued);
    return sent == null ? null : _sentMessage(sent);
  }

  static DateTime _time(int micros) =>
      DateTime.fromMicrosecondsSinceEpoch(micros);

  static ChatMessage _sentMessage(MessageRow row) => ChatMessage(
    id: row.id,
    conversationId: row.conversationId,
    senderId: row.senderId,
    body: row.body,
    status: MessageStatus.sent,
    createdAt: _time(row.createdAtMicros),
    seq: row.seq,
    sentAt: _time(row.createdAtMicros),
  );

  static ChatMessage _queuedMessage(String userId, OutboxRow row) =>
      ChatMessage(
        id: row.id,
        conversationId: row.conversationId,
        senderId: userId,
        body: row.body,
        status: row.failed ? MessageStatus.failed : MessageStatus.pending,
        createdAt: _time(row.createdAtMicros),
      );

  Future<List<ChatMessage>> _read(String userId, String chatId) async {
    // A message below the block would show with others missing above it.
    final oldest = await _oldestInBlock(userId, chatId) ?? 0;
    final sent =
        await (_database.select(_database.messages)
              ..where(
                (row) =>
                    row.ownerId.equals(userId) &
                    row.conversationId.equals(chatId) &
                    row.seq.isBiggerOrEqualValue(oldest),
              )
              ..orderBy([(row) => OrderingTerm.asc(row.seq)]))
            .get();
    final queued =
        await (_database.select(_database.outboxMessages)
              ..where(
                (row) =>
                    row.ownerId.equals(userId) &
                    row.conversationId.equals(chatId),
              )
              ..orderBy([(row) => OrderingTerm.asc(row.position)]))
            .get();
    final stored = {for (final row in sent) row.id};

    return [
      for (final row in sent) _sentMessage(row),
      for (final row in queued)
        if (!stored.contains(row.id)) _queuedMessage(userId, row),
    ];
  }

  /// Trimmed as the server does it, and without what it cannot store: NUL and
  /// unpaired surrogates, which it would reject on every retry.
  static String _clean(String body) => String.fromCharCodes(
    body.runes.where((rune) => rune != 0 && (rune < 0xD800 || rune > 0xDFFF)),
  ).trim();
}
