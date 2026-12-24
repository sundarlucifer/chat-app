import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// The local database, the only source the UI reads from (Q36).
///
/// Each story that adds a table lists it in `tables`, raises [schemaVersion]
/// and adds the `onUpgrade` step for that version. Without the step, Drift
/// fails the upgrade instead of opening a database with a table missing.
@DriftDatabase()
class AppDatabase extends _$AppDatabase {
  new(super.e);

  /// The on-device database, opened on first use.
  new open() : super(driftDatabase(name: 'chat_app'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
