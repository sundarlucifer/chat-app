import 'package:drift/drift.dart';

part 'linked_database.g.dart';

class Parents extends Table {
  IntColumn get id => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class Children extends Table {
  IntColumn get id => integer()();
  IntColumn get parentId => integer().references(Parents, #id)();
  TextColumn get body => text()();
  BoolColumn get seen => boolean()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Two tables joined by a foreign key, parent first, for testing `wipe()`
/// against tables that the app database doesn't have yet.
@DriftDatabase(tables: [Parents, Children])
class LinkedDatabase extends _$LinkedDatabase {
  new(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
