// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CompletedAccountsTable extends CompletedAccounts
    with TableInfo<$CompletedAccountsTable, CompletedAccount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CompletedAccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'completed_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CompletedAccount> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  CompletedAccount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CompletedAccount(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
    );
  }

  @override
  $CompletedAccountsTable createAlias(String alias) {
    return $CompletedAccountsTable(attachedDatabase, alias);
  }
}

class CompletedAccount extends DataClass
    implements Insertable<CompletedAccount> {
  final String userId;
  const CompletedAccount({required this.userId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    return map;
  }

  CompletedAccountsCompanion toCompanion(bool nullToAbsent) {
    return CompletedAccountsCompanion(userId: Value(userId));
  }

  factory CompletedAccount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CompletedAccount(
      userId: serializer.fromJson<String>(json['userId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'userId': serializer.toJson<String>(userId)};
  }

  CompletedAccount copyWith({String? userId}) =>
      CompletedAccount(userId: userId ?? this.userId);
  CompletedAccount copyWithCompanion(CompletedAccountsCompanion data) {
    return CompletedAccount(
      userId: data.userId.present ? data.userId.value : this.userId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CompletedAccount(')
          ..write('userId: $userId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => userId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CompletedAccount && other.userId == this.userId);
}

class CompletedAccountsCompanion extends UpdateCompanion<CompletedAccount> {
  final Value<String> userId;
  final Value<int> rowid;
  const CompletedAccountsCompanion({
    this.userId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CompletedAccountsCompanion.insert({
    required String userId,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId);
  static Insertable<CompletedAccount> custom({
    Expression<String>? userId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CompletedAccountsCompanion copyWith({
    Value<String>? userId,
    Value<int>? rowid,
  }) {
    return CompletedAccountsCompanion(
      userId: userId ?? this.userId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CompletedAccountsCompanion(')
          ..write('userId: $userId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CompletedAccountsTable completedAccounts =
      $CompletedAccountsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [completedAccounts];
}

typedef $$CompletedAccountsTableCreateCompanionBuilder =
    CompletedAccountsCompanion Function({
      required String userId,
      Value<int> rowid,
    });
typedef $$CompletedAccountsTableUpdateCompanionBuilder =
    CompletedAccountsCompanion Function({
      Value<String> userId,
      Value<int> rowid,
    });

class $$CompletedAccountsTableFilterComposer
    extends Composer<_$AppDatabase, $CompletedAccountsTable> {
  $$CompletedAccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CompletedAccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $CompletedAccountsTable> {
  $$CompletedAccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CompletedAccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CompletedAccountsTable> {
  $$CompletedAccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);
}

class $$CompletedAccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CompletedAccountsTable,
          CompletedAccount,
          $$CompletedAccountsTableFilterComposer,
          $$CompletedAccountsTableOrderingComposer,
          $$CompletedAccountsTableAnnotationComposer,
          $$CompletedAccountsTableCreateCompanionBuilder,
          $$CompletedAccountsTableUpdateCompanionBuilder,
          (
            CompletedAccount,
            BaseReferences<
              _$AppDatabase,
              $CompletedAccountsTable,
              CompletedAccount
            >,
          ),
          CompletedAccount,
          PrefetchHooks Function()
        > {
  $$CompletedAccountsTableTableManager(
    _$AppDatabase db,
    $CompletedAccountsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CompletedAccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CompletedAccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CompletedAccountsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback: ({
            Value<String> userId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => CompletedAccountsCompanion(userId: userId, rowid: rowid),
          createCompanionCallback: ({
            required String userId,
            Value<int> rowid = const Value.absent(),
          }) => CompletedAccountsCompanion.insert(userId: userId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CompletedAccountsTable, CompletedAccount>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CompletedAccountsTable,
                    CompletedAccount
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CompletedAccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CompletedAccountsTable,
      CompletedAccount,
      $$CompletedAccountsTableFilterComposer,
      $$CompletedAccountsTableOrderingComposer,
      $$CompletedAccountsTableAnnotationComposer,
      $$CompletedAccountsTableCreateCompanionBuilder,
      $$CompletedAccountsTableUpdateCompanionBuilder,
      (
        CompletedAccount,
        BaseReferences<
          _$AppDatabase,
          $CompletedAccountsTable,
          CompletedAccount
        >,
      ),
      CompletedAccount,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CompletedAccountsTableTableManager get completedAccounts =>
      $$CompletedAccountsTableTableManager(_db, _db.completedAccounts);
}
