import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Accounts known to have finished signup, so the app can open without a
/// connection (Q73). Logout wipes it with everything else.
class CompletedAccounts extends Table {
  TextColumn get userId => text()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// Profiles as last seen on the server, keyed by user so that an account never
/// reads another's (Q21).
class CachedProfiles extends Table {
  TextColumn get userId => text()();
  TextColumn get username => text()();
  TextColumn get displayName => text()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// The accepted friends of the account [ownerId] (Q21), as last fetched.
class CachedFriends extends Table {
  TextColumn get ownerId => text()();
  TextColumn get userId => text()();
  TextColumn get username => text()();
  TextColumn get displayName => text()();

  @override
  Set<Column<Object>> get primaryKey => {ownerId, userId};
}

/// The pending friend requests to and from the account [ownerId].
class CachedFriendRequests extends Table {
  TextColumn get ownerId => text()();

  /// The other person.
  TextColumn get userId => text()();
  TextColumn get username => text()();
  TextColumn get displayName => text()();
  BoolColumn get incoming => boolean()();

  /// An integer because Drift's date columns drop the fraction of a second.
  IntColumn get createdAtMicros => integer()();

  @override
  Set<Column<Object>> get primaryKey => {ownerId, userId};
}

/// Accounts whose friend lists have been fetched at least once, which tells
/// an empty cache from one that was never filled.
class FriendsSyncs extends Table {
  TextColumn get ownerId => text()();

  @override
  Set<Column<Object>> get primaryKey => {ownerId};
}

/// The chats of the account [ownerId].
@DataClassName('ConversationRow')
class Conversations extends Table {
  TextColumn get ownerId => text()();

  /// Derived from the two user IDs (Q69).
  TextColumn get id => text()();
  TextColumn get peerId => text()();

  /// The newest sequence number with everything before it fetched. A message
  /// sent from here may be cached above it, over messages not yet fetched.
  IntColumn get syncedSeq => integer().withDefault(const Constant(0))();

  /// The partner's display name, kept for someone who is not a friend (Q79).
  TextColumn get peerName => text().nullable()();

  /// The partner's username, kept like [peerName] (Q81). Null on a row cached
  /// before the column, until it is next fetched.
  TextColumn get peerUsername => text().nullable()();

  /// The highest the server has confirmed as this account's read pointer from
  /// this device, so that only what raises it is sent (Q66).
  IntColumn get readSeq => integer().withDefault(const Constant(0))();

  /// How many of the partner's messages are above the account's read pointer,
  /// as the server counts them.
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();

  /// The partner's read pointer as last fetched: how far they have read
  /// (Q23). 0 until they have read something.
  IntColumn get peerReadSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {ownerId, id};
}

/// The accounts [ownerId] whose chats have been fetched in full at least
/// once, which tells an account with no chats from one not fetched yet.
class ChatsSyncs extends Table {
  TextColumn get ownerId => text()();

  @override
  Set<Column<Object>> get primaryKey => {ownerId};
}

/// The messages the server has stored, as seen by the account [ownerId].
@DataClassName('MessageRow')
class Messages extends Table {
  TextColumn get ownerId => text()();
  TextColumn get id => text()();
  TextColumn get conversationId => text()();
  TextColumn get senderId => text()();

  /// The server's order within the conversation (Q20).
  IntColumn get seq => integer()();
  TextColumn get body => text()();

  /// When the server received it, as an integer to keep the fraction of a
  /// second.
  IntColumn get createdAtMicros => integer()();

  @override
  Set<Column<Object>> get primaryKey => {ownerId, id};
}

/// The messages of the account [ownerId] that the server has not yet stored.
@DataClassName('OutboxRow')
class OutboxMessages extends Table {
  /// The order of writing, which the clock cannot give if it is set back.
  IntColumn get position => integer().autoIncrement()();
  TextColumn get ownerId => text()();

  /// Generated here and sent unchanged on every attempt (Q18).
  TextColumn get id => text()();
  TextColumn get conversationId => text()();
  TextColumn get body => text()();

  /// When it was written, by this device's clock.
  IntColumn get createdAtMicros => integer()();

  /// Rejected by the server for good, so never sent again (Q31).
  BoolColumn get failed => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {ownerId, id},
  ];
}

/// The local database, the only source the UI reads from (Q36).
///
/// Each story that adds a table lists it in `tables`, raises [schemaVersion]
/// and adds the `onUpgrade` step for that version. Without the step, Drift
/// fails the upgrade instead of opening a database with a table missing.
@DriftDatabase(
  tables: [
    CompletedAccounts,
    CachedProfiles,
    CachedFriends,
    CachedFriendRequests,
    FriendsSyncs,
    Conversations,
    Messages,
    OutboxMessages,
    ChatsSyncs,
  ],
)
class AppDatabase extends _$AppDatabase {
  new(super.e);

  /// The on-device database, opened on first use.
  new open()
    : super(
        driftDatabase(
          name: 'chat_app',
          // Ignored on Android. The web build, for development only (Q78),
          // loads both files from `web/`.
          web: DriftWebOptions(
            sqlite3Wasm: Uri.parse('sqlite3.wasm'),
            driftWorker: Uri.parse('drift_worker.js'),
          ),
        ),
      );

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, _) async {
      if (from < 2) await migrator.createTable(completedAccounts);
      if (from < 3) await migrator.createTable(cachedProfiles);
      if (from < 4) {
        await migrator.createTable(cachedFriends);
        await migrator.createTable(cachedFriendRequests);
        await migrator.createTable(friendsSyncs);
      }
      if (from < 5) {
        await migrator.createTable(conversations);
        await migrator.createTable(messages);
        await migrator.createTable(outboxMessages);
      }
      // An older database has just had the table created, column and all.
      if (from == 5) {
        await migrator.addColumn(conversations, conversations.syncedSeq);
      }
      if (from == 5 || from == 6) {
        await migrator.addColumn(conversations, conversations.peerName);
      }
      if (from < 7) await migrator.createTable(chatsSyncs);
      if (from >= 5 && from < 8) {
        await migrator.addColumn(conversations, conversations.readSeq);
        await migrator.addColumn(conversations, conversations.unreadCount);
      }
      if (from >= 5 && from < 9) {
        await migrator.addColumn(conversations, conversations.peerReadSeq);
      }
      if (from >= 5 && from < 10) {
        await migrator.addColumn(conversations, conversations.peerUsername);
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
