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
  int get schemaVersion => 4;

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
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
