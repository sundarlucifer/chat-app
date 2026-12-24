import 'package:drift/drift.dart';

/// Clearing the local data on logout (Q29).
extension Wipe on GeneratedDatabase {
  /// Deletes every row of every registered table, all or nothing.
  Future<void> wipe() => transaction(() async {
    // Tables are cleared in no particular order.
    await customStatement('PRAGMA defer_foreign_keys = ON');
    for (final table in allTables) {
      await delete(table).go();
    }
  });
}
