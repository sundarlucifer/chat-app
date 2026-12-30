import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/db/wipe.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/table_rows.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('creates schema version 10 with foreign keys enforced', () async {
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    final keys = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(version.read<int>('user_version'), 10);
    expect(keys.read<int>('foreign_keys'), 1);
  });

  test('upgrades a version 1 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA user_version = 1'),
      ),
    );

    expect(await db.select(db.completedAccounts).get(), isEmpty);
    expect(await db.select(db.cachedProfiles).get(), isEmpty);
  });

  test('upgrades a version 2 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(
            'CREATE TABLE completed_accounts '
            '(user_id TEXT NOT NULL PRIMARY KEY)',
          )
          ..execute('PRAGMA user_version = 2'),
      ),
    );

    expect(await db.select(db.cachedProfiles).get(), isEmpty);
  });

  test('upgrades a version 3 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA user_version = 3'),
      ),
    );

    expect(await db.select(db.cachedFriends).get(), isEmpty);
    expect(await db.select(db.cachedFriendRequests).get(), isEmpty);
    expect(await db.select(db.friendsSyncs).get(), isEmpty);
  });

  test('upgrades a version 4 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA user_version = 4'),
      ),
    );

    expect(await db.select(db.conversations).get(), isEmpty);
    expect(await db.select(db.messages).get(), isEmpty);
    expect(await db.select(db.outboxMessages).get(), isEmpty);
  });

  test('upgrades a version 5 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(
            'CREATE TABLE conversations (owner_id TEXT NOT NULL, '
            'id TEXT NOT NULL, peer_id TEXT NOT NULL, '
            'PRIMARY KEY (owner_id, id))',
          )
          ..execute("INSERT INTO conversations VALUES ('me', 'chat', 'peer')")
          ..execute('PRAGMA user_version = 5'),
      ),
    );

    expect((await db.select(db.conversations).getSingle()).syncedSeq, 0);
  });

  test('upgrades a version 6 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(
            'CREATE TABLE conversations (owner_id TEXT NOT NULL, '
            'id TEXT NOT NULL, peer_id TEXT NOT NULL, '
            'synced_seq INTEGER NOT NULL DEFAULT 0, '
            'PRIMARY KEY (owner_id, id))',
          )
          ..execute(
            "INSERT INTO conversations VALUES ('me', 'chat', 'peer', 3)",
          )
          ..execute('PRAGMA user_version = 6'),
      ),
    );

    final chat = await db.select(db.conversations).getSingle();

    expect(chat.syncedSeq, 3);
    expect(chat.peerName, isNull);
    expect(await db.select(db.chatsSyncs).get(), isEmpty);
  });

  test('upgrades a version 7 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(
            'CREATE TABLE conversations (owner_id TEXT NOT NULL, '
            'id TEXT NOT NULL, peer_id TEXT NOT NULL, '
            'synced_seq INTEGER NOT NULL DEFAULT 0, peer_name TEXT, '
            'PRIMARY KEY (owner_id, id))',
          )
          ..execute(
            "INSERT INTO conversations VALUES ('me', 'chat', 'peer', 3, 'M')",
          )
          ..execute('PRAGMA user_version = 7'),
      ),
    );

    final chat = await db.select(db.conversations).getSingle();

    expect(chat.readSeq, 0);
    expect(chat.unreadCount, 0);
    expect(chat.peerReadSeq, 0);
  });

  test('upgrades a version 8 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(
            'CREATE TABLE conversations (owner_id TEXT NOT NULL, '
            'id TEXT NOT NULL, peer_id TEXT NOT NULL, '
            'synced_seq INTEGER NOT NULL DEFAULT 0, peer_name TEXT, '
            'read_seq INTEGER NOT NULL DEFAULT 0, '
            'unread_count INTEGER NOT NULL DEFAULT 0, '
            'PRIMARY KEY (owner_id, id))',
          )
          ..execute(
            'INSERT INTO conversations '
            "VALUES ('me', 'chat', 'peer', 3, 'M', 2, 1)",
          )
          ..execute('PRAGMA user_version = 8'),
      ),
    );

    final chat = await db.select(db.conversations).getSingle();

    expect(chat.readSeq, 2);
    expect(chat.peerReadSeq, 0);
  });

  test('upgrades a version 9 database', () async {
    await db.close();
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(
            'CREATE TABLE conversations (owner_id TEXT NOT NULL, '
            'id TEXT NOT NULL, peer_id TEXT NOT NULL, '
            'synced_seq INTEGER NOT NULL DEFAULT 0, peer_name TEXT, '
            'read_seq INTEGER NOT NULL DEFAULT 0, '
            'unread_count INTEGER NOT NULL DEFAULT 0, '
            'peer_read_seq INTEGER NOT NULL DEFAULT 0, '
            'PRIMARY KEY (owner_id, id))',
          )
          ..execute(
            'INSERT INTO conversations '
            "VALUES ('me', 'chat', 'peer', 3, 'M', 2, 1, 2)",
          )
          ..execute('PRAGMA user_version = 9'),
      ),
    );

    final chat = await db.select(db.conversations).getSingle();

    expect(chat.peerName, 'M');
    expect(chat.peerReadSeq, 2);
    expect(chat.peerUsername, isNull);
  });

  // Seeds whatever tables exist, so a table a later story adds outside the
  // Drift registry, which wipe() would miss, fails here.
  test('wipe empties every table in the app schema', () async {
    await seedEveryTable(db);

    await db.wipe();

    expect((await rowCounts(db)).values, everyElement(0));
  });
}
