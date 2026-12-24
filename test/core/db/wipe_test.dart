import 'package:chat_app/core/db/wipe.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/linked_database.dart';
import '../../helpers/table_rows.dart';

void main() {
  late LinkedDatabase db;

  setUp(() => db = LinkedDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('empties every table, whatever order its foreign keys need', () async {
    await seedEveryTable(db);
    expect(await rowCounts(db), {'parents': 1, 'children': 1});

    await db.wipe();

    expect(await rowCounts(db), {'parents': 0, 'children': 0});
  });

  test('updates streams watching a wiped table', () async {
    await seedEveryTable(db);
    final lengths = db.select(db.parents).watch().map((rows) => rows.length);
    final expectation = expectLater(lengths, emitsInOrder([1, 0]));
    await pumpEventQueue();

    await db.wipe();

    await expectation;
  });
}
