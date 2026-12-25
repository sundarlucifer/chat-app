import 'package:chat_app/core/db/app_database.dart';
import 'package:chat_app/core/db/wipe.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/table_rows.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('creates schema version 1 with foreign keys enforced', () async {
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    final keys = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(version.read<int>('user_version'), 1);
    expect(keys.read<int>('foreign_keys'), 1);
  });

  // Seeds whatever tables exist, so a table a later story adds outside the
  // Drift registry, which wipe() would miss, fails here.
  test('wipe empties every table in the app schema', () async {
    await seedEveryTable(db);

    await db.wipe();

    expect((await rowCounts(db)).values, everyElement(0));
  });
}
