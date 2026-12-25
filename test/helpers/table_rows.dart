import 'package:drift/drift.dart';

/// Row count per table, read from SQLite itself so that a table is included
/// however it was created.
Future<Map<String, int>> rowCounts(GeneratedDatabase db) async => {
  for (final table in await _tableNames(db))
    table:
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM "$table"')
                .getSingle())
            .read<int>('n'),
};

/// Inserts one row into every table, with a value in every column.
///
/// Needs no per-table code, so a new table is seeded without touching this.
Future<void> seedEveryTable(GeneratedDatabase db) async {
  await db.customStatement('PRAGMA foreign_keys = OFF');
  for (final table in await _tableNames(db)) {
    final columns = await db.customSelect('PRAGMA table_info("$table")').get();
    final values = columns.map(
      (column) => switch (column.read<String>('type').toUpperCase()) {
        'INTEGER' || 'REAL' => '1',
        'BLOB' => "x'01'",
        _ => "'x'",
      },
    );
    await db.customStatement(
      'INSERT INTO "$table" VALUES (${values.join(', ')})',
    );
  }
  await db.customStatement('PRAGMA foreign_keys = ON');
}

Future<List<String>> _tableNames(GeneratedDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        r"AND name NOT LIKE 'sqlite\_%' ESCAPE '\'",
      )
      .get();
  return [for (final row in rows) row.read<String>('name')];
}
