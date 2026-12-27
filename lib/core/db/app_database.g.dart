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

class $CachedProfilesTable extends CachedProfiles
    with TableInfo<$CachedProfilesTable, CachedProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, username, displayName];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedProfile> instance, {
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
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  CachedProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedProfile(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
    );
  }

  @override
  $CachedProfilesTable createAlias(String alias) {
    return $CachedProfilesTable(attachedDatabase, alias);
  }
}

class CachedProfile extends DataClass implements Insertable<CachedProfile> {
  final String userId;
  final String username;
  final String displayName;
  const CachedProfile({
    required this.userId,
    required this.username,
    required this.displayName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['username'] = Variable<String>(username);
    map['display_name'] = Variable<String>(displayName);
    return map;
  }

  CachedProfilesCompanion toCompanion(bool nullToAbsent) {
    return CachedProfilesCompanion(
      userId: Value(userId),
      username: Value(username),
      displayName: Value(displayName),
    );
  }

  factory CachedProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedProfile(
      userId: serializer.fromJson<String>(json['userId']),
      username: serializer.fromJson<String>(json['username']),
      displayName: serializer.fromJson<String>(json['displayName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'username': serializer.toJson<String>(username),
      'displayName': serializer.toJson<String>(displayName),
    };
  }

  CachedProfile copyWith({
    String? userId,
    String? username,
    String? displayName,
  }) => CachedProfile(
    userId: userId ?? this.userId,
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
  );
  CachedProfile copyWithCompanion(CachedProfilesCompanion data) {
    return CachedProfile(
      userId: data.userId.present ? data.userId.value : this.userId,
      username: data.username.present ? data.username.value : this.username,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedProfile(')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, username, displayName);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedProfile &&
          other.userId == this.userId &&
          other.username == this.username &&
          other.displayName == this.displayName);
}

class CachedProfilesCompanion extends UpdateCompanion<CachedProfile> {
  final Value<String> userId;
  final Value<String> username;
  final Value<String> displayName;
  final Value<int> rowid;
  const CachedProfilesCompanion({
    this.userId = const Value.absent(),
    this.username = const Value.absent(),
    this.displayName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedProfilesCompanion.insert({
    required String userId,
    required String username,
    required String displayName,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       username = Value(username),
       displayName = Value(displayName);
  static Insertable<CachedProfile> custom({
    Expression<String>? userId,
    Expression<String>? username,
    Expression<String>? displayName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (username != null) 'username': username,
      if (displayName != null) 'display_name': displayName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedProfilesCompanion copyWith({
    Value<String>? userId,
    Value<String>? username,
    Value<String>? displayName,
    Value<int>? rowid,
  }) {
    return CachedProfilesCompanion(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedProfilesCompanion(')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFriendsTable extends CachedFriends
    with TableInfo<$CachedFriendsTable, CachedFriend> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFriendsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    userId,
    username,
    displayName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_friends';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFriend> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, userId};
  @override
  CachedFriend map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFriend(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
    );
  }

  @override
  $CachedFriendsTable createAlias(String alias) {
    return $CachedFriendsTable(attachedDatabase, alias);
  }
}

class CachedFriend extends DataClass implements Insertable<CachedFriend> {
  final String ownerId;
  final String userId;
  final String username;
  final String displayName;
  const CachedFriend({
    required this.ownerId,
    required this.userId,
    required this.username,
    required this.displayName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['user_id'] = Variable<String>(userId);
    map['username'] = Variable<String>(username);
    map['display_name'] = Variable<String>(displayName);
    return map;
  }

  CachedFriendsCompanion toCompanion(bool nullToAbsent) {
    return CachedFriendsCompanion(
      ownerId: Value(ownerId),
      userId: Value(userId),
      username: Value(username),
      displayName: Value(displayName),
    );
  }

  factory CachedFriend.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFriend(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      userId: serializer.fromJson<String>(json['userId']),
      username: serializer.fromJson<String>(json['username']),
      displayName: serializer.fromJson<String>(json['displayName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'userId': serializer.toJson<String>(userId),
      'username': serializer.toJson<String>(username),
      'displayName': serializer.toJson<String>(displayName),
    };
  }

  CachedFriend copyWith({
    String? ownerId,
    String? userId,
    String? username,
    String? displayName,
  }) => CachedFriend(
    ownerId: ownerId ?? this.ownerId,
    userId: userId ?? this.userId,
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
  );
  CachedFriend copyWithCompanion(CachedFriendsCompanion data) {
    return CachedFriend(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      userId: data.userId.present ? data.userId.value : this.userId,
      username: data.username.present ? data.username.value : this.username,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFriend(')
          ..write('ownerId: $ownerId, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(ownerId, userId, username, displayName);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFriend &&
          other.ownerId == this.ownerId &&
          other.userId == this.userId &&
          other.username == this.username &&
          other.displayName == this.displayName);
}

class CachedFriendsCompanion extends UpdateCompanion<CachedFriend> {
  final Value<String> ownerId;
  final Value<String> userId;
  final Value<String> username;
  final Value<String> displayName;
  final Value<int> rowid;
  const CachedFriendsCompanion({
    this.ownerId = const Value.absent(),
    this.userId = const Value.absent(),
    this.username = const Value.absent(),
    this.displayName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFriendsCompanion.insert({
    required String ownerId,
    required String userId,
    required String username,
    required String displayName,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       userId = Value(userId),
       username = Value(username),
       displayName = Value(displayName);
  static Insertable<CachedFriend> custom({
    Expression<String>? ownerId,
    Expression<String>? userId,
    Expression<String>? username,
    Expression<String>? displayName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (userId != null) 'user_id': userId,
      if (username != null) 'username': username,
      if (displayName != null) 'display_name': displayName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFriendsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? userId,
    Value<String>? username,
    Value<String>? displayName,
    Value<int>? rowid,
  }) {
    return CachedFriendsCompanion(
      ownerId: ownerId ?? this.ownerId,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFriendsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFriendRequestsTable extends CachedFriendRequests
    with TableInfo<$CachedFriendRequestsTable, CachedFriendRequest> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFriendRequestsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _incomingMeta = const VerificationMeta(
    'incoming',
  );
  @override
  late final GeneratedColumn<bool> incoming = GeneratedColumn<bool>(
    'incoming',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("incoming" IN (0, 1))',
    ),
  );
  static const VerificationMeta _createdAtMicrosMeta = const VerificationMeta(
    'createdAtMicros',
  );
  @override
  late final GeneratedColumn<int> createdAtMicros = GeneratedColumn<int>(
    'created_at_micros',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    userId,
    username,
    displayName,
    incoming,
    createdAtMicros,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_friend_requests';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFriendRequest> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('incoming')) {
      context.handle(
        _incomingMeta,
        incoming.isAcceptableOrUnknown(data['incoming']!, _incomingMeta),
      );
    } else if (isInserting) {
      context.missing(_incomingMeta);
    }
    if (data.containsKey('created_at_micros')) {
      context.handle(
        _createdAtMicrosMeta,
        createdAtMicros.isAcceptableOrUnknown(
          data['created_at_micros']!,
          _createdAtMicrosMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMicrosMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, userId};
  @override
  CachedFriendRequest map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFriendRequest(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      incoming: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}incoming'],
      )!,
      createdAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_micros'],
      )!,
    );
  }

  @override
  $CachedFriendRequestsTable createAlias(String alias) {
    return $CachedFriendRequestsTable(attachedDatabase, alias);
  }
}

class CachedFriendRequest extends DataClass
    implements Insertable<CachedFriendRequest> {
  final String ownerId;

  /// The other person.
  final String userId;
  final String username;
  final String displayName;
  final bool incoming;

  /// An integer because Drift's date columns drop the fraction of a second.
  final int createdAtMicros;
  const CachedFriendRequest({
    required this.ownerId,
    required this.userId,
    required this.username,
    required this.displayName,
    required this.incoming,
    required this.createdAtMicros,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['user_id'] = Variable<String>(userId);
    map['username'] = Variable<String>(username);
    map['display_name'] = Variable<String>(displayName);
    map['incoming'] = Variable<bool>(incoming);
    map['created_at_micros'] = Variable<int>(createdAtMicros);
    return map;
  }

  CachedFriendRequestsCompanion toCompanion(bool nullToAbsent) {
    return CachedFriendRequestsCompanion(
      ownerId: Value(ownerId),
      userId: Value(userId),
      username: Value(username),
      displayName: Value(displayName),
      incoming: Value(incoming),
      createdAtMicros: Value(createdAtMicros),
    );
  }

  factory CachedFriendRequest.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFriendRequest(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      userId: serializer.fromJson<String>(json['userId']),
      username: serializer.fromJson<String>(json['username']),
      displayName: serializer.fromJson<String>(json['displayName']),
      incoming: serializer.fromJson<bool>(json['incoming']),
      createdAtMicros: serializer.fromJson<int>(json['createdAtMicros']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'userId': serializer.toJson<String>(userId),
      'username': serializer.toJson<String>(username),
      'displayName': serializer.toJson<String>(displayName),
      'incoming': serializer.toJson<bool>(incoming),
      'createdAtMicros': serializer.toJson<int>(createdAtMicros),
    };
  }

  CachedFriendRequest copyWith({
    String? ownerId,
    String? userId,
    String? username,
    String? displayName,
    bool? incoming,
    int? createdAtMicros,
  }) => CachedFriendRequest(
    ownerId: ownerId ?? this.ownerId,
    userId: userId ?? this.userId,
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
    incoming: incoming ?? this.incoming,
    createdAtMicros: createdAtMicros ?? this.createdAtMicros,
  );
  CachedFriendRequest copyWithCompanion(CachedFriendRequestsCompanion data) {
    return CachedFriendRequest(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      userId: data.userId.present ? data.userId.value : this.userId,
      username: data.username.present ? data.username.value : this.username,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      incoming: data.incoming.present ? data.incoming.value : this.incoming,
      createdAtMicros: data.createdAtMicros.present
          ? data.createdAtMicros.value
          : this.createdAtMicros,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFriendRequest(')
          ..write('ownerId: $ownerId, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('incoming: $incoming, ')
          ..write('createdAtMicros: $createdAtMicros')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    userId,
    username,
    displayName,
    incoming,
    createdAtMicros,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFriendRequest &&
          other.ownerId == this.ownerId &&
          other.userId == this.userId &&
          other.username == this.username &&
          other.displayName == this.displayName &&
          other.incoming == this.incoming &&
          other.createdAtMicros == this.createdAtMicros);
}

class CachedFriendRequestsCompanion
    extends UpdateCompanion<CachedFriendRequest> {
  final Value<String> ownerId;
  final Value<String> userId;
  final Value<String> username;
  final Value<String> displayName;
  final Value<bool> incoming;
  final Value<int> createdAtMicros;
  final Value<int> rowid;
  const CachedFriendRequestsCompanion({
    this.ownerId = const Value.absent(),
    this.userId = const Value.absent(),
    this.username = const Value.absent(),
    this.displayName = const Value.absent(),
    this.incoming = const Value.absent(),
    this.createdAtMicros = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFriendRequestsCompanion.insert({
    required String ownerId,
    required String userId,
    required String username,
    required String displayName,
    required bool incoming,
    required int createdAtMicros,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       userId = Value(userId),
       username = Value(username),
       displayName = Value(displayName),
       incoming = Value(incoming),
       createdAtMicros = Value(createdAtMicros);
  static Insertable<CachedFriendRequest> custom({
    Expression<String>? ownerId,
    Expression<String>? userId,
    Expression<String>? username,
    Expression<String>? displayName,
    Expression<bool>? incoming,
    Expression<int>? createdAtMicros,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (userId != null) 'user_id': userId,
      if (username != null) 'username': username,
      if (displayName != null) 'display_name': displayName,
      if (incoming != null) 'incoming': incoming,
      if (createdAtMicros != null) 'created_at_micros': createdAtMicros,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFriendRequestsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? userId,
    Value<String>? username,
    Value<String>? displayName,
    Value<bool>? incoming,
    Value<int>? createdAtMicros,
    Value<int>? rowid,
  }) {
    return CachedFriendRequestsCompanion(
      ownerId: ownerId ?? this.ownerId,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      incoming: incoming ?? this.incoming,
      createdAtMicros: createdAtMicros ?? this.createdAtMicros,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (incoming.present) {
      map['incoming'] = Variable<bool>(incoming.value);
    }
    if (createdAtMicros.present) {
      map['created_at_micros'] = Variable<int>(createdAtMicros.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFriendRequestsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('incoming: $incoming, ')
          ..write('createdAtMicros: $createdAtMicros, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FriendsSyncsTable extends FriendsSyncs
    with TableInfo<$FriendsSyncsTable, FriendsSync> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FriendsSyncsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [ownerId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'friends_syncs';
  @override
  VerificationContext validateIntegrity(
    Insertable<FriendsSync> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId};
  @override
  FriendsSync map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FriendsSync(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
    );
  }

  @override
  $FriendsSyncsTable createAlias(String alias) {
    return $FriendsSyncsTable(attachedDatabase, alias);
  }
}

class FriendsSync extends DataClass implements Insertable<FriendsSync> {
  final String ownerId;
  const FriendsSync({required this.ownerId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    return map;
  }

  FriendsSyncsCompanion toCompanion(bool nullToAbsent) {
    return FriendsSyncsCompanion(ownerId: Value(ownerId));
  }

  factory FriendsSync.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FriendsSync(ownerId: serializer.fromJson<String>(json['ownerId']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'ownerId': serializer.toJson<String>(ownerId)};
  }

  FriendsSync copyWith({String? ownerId}) =>
      FriendsSync(ownerId: ownerId ?? this.ownerId);
  FriendsSync copyWithCompanion(FriendsSyncsCompanion data) {
    return FriendsSync(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FriendsSync(')
          ..write('ownerId: $ownerId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => ownerId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FriendsSync && other.ownerId == this.ownerId);
}

class FriendsSyncsCompanion extends UpdateCompanion<FriendsSync> {
  final Value<String> ownerId;
  final Value<int> rowid;
  const FriendsSyncsCompanion({
    this.ownerId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FriendsSyncsCompanion.insert({
    required String ownerId,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId);
  static Insertable<FriendsSync> custom({
    Expression<String>? ownerId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FriendsSyncsCompanion copyWith({Value<String>? ownerId, Value<int>? rowid}) {
    return FriendsSyncsCompanion(
      ownerId: ownerId ?? this.ownerId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FriendsSyncsCompanion(')
          ..write('ownerId: $ownerId, ')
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
  late final $CachedProfilesTable cachedProfiles = $CachedProfilesTable(this);
  late final $CachedFriendsTable cachedFriends = $CachedFriendsTable(this);
  late final $CachedFriendRequestsTable cachedFriendRequests =
      $CachedFriendRequestsTable(this);
  late final $FriendsSyncsTable friendsSyncs = $FriendsSyncsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    completedAccounts,
    cachedProfiles,
    cachedFriends,
    cachedFriendRequests,
    friendsSyncs,
  ];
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
typedef $$CachedProfilesTableCreateCompanionBuilder =
    CachedProfilesCompanion Function({
      required String userId,
      required String username,
      required String displayName,
      Value<int> rowid,
    });
typedef $$CachedProfilesTableUpdateCompanionBuilder =
    CachedProfilesCompanion Function({
      Value<String> userId,
      Value<String> username,
      Value<String> displayName,
      Value<int> rowid,
    });

class $$CachedProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedProfilesTable> {
  $$CachedProfilesTableFilterComposer({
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

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedProfilesTable> {
  $$CachedProfilesTableOrderingComposer({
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

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedProfilesTable> {
  $$CachedProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );
}

class $$CachedProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedProfilesTable,
          CachedProfile,
          $$CachedProfilesTableFilterComposer,
          $$CachedProfilesTableOrderingComposer,
          $$CachedProfilesTableAnnotationComposer,
          $$CachedProfilesTableCreateCompanionBuilder,
          $$CachedProfilesTableUpdateCompanionBuilder,
          (
            CachedProfile,
            BaseReferences<_$AppDatabase, $CachedProfilesTable, CachedProfile>,
          ),
          CachedProfile,
          PrefetchHooks Function()
        > {
  $$CachedProfilesTableTableManager(
    _$AppDatabase db,
    $CachedProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedProfilesCompanion(
                userId: userId,
                username: username,
                displayName: displayName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String username,
                required String displayName,
                Value<int> rowid = const Value.absent(),
              }) => CachedProfilesCompanion.insert(
                userId: userId,
                username: username,
                displayName: displayName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedProfilesTable, CachedProfile>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedProfilesTable,
                    CachedProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedProfilesTable,
      CachedProfile,
      $$CachedProfilesTableFilterComposer,
      $$CachedProfilesTableOrderingComposer,
      $$CachedProfilesTableAnnotationComposer,
      $$CachedProfilesTableCreateCompanionBuilder,
      $$CachedProfilesTableUpdateCompanionBuilder,
      (
        CachedProfile,
        BaseReferences<_$AppDatabase, $CachedProfilesTable, CachedProfile>,
      ),
      CachedProfile,
      PrefetchHooks Function()
    >;
typedef $$CachedFriendsTableCreateCompanionBuilder =
    CachedFriendsCompanion Function({
      required String ownerId,
      required String userId,
      required String username,
      required String displayName,
      Value<int> rowid,
    });
typedef $$CachedFriendsTableUpdateCompanionBuilder =
    CachedFriendsCompanion Function({
      Value<String> ownerId,
      Value<String> userId,
      Value<String> username,
      Value<String> displayName,
      Value<int> rowid,
    });

class $$CachedFriendsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFriendsTable> {
  $$CachedFriendsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFriendsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFriendsTable> {
  $$CachedFriendsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFriendsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFriendsTable> {
  $$CachedFriendsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );
}

class $$CachedFriendsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFriendsTable,
          CachedFriend,
          $$CachedFriendsTableFilterComposer,
          $$CachedFriendsTableOrderingComposer,
          $$CachedFriendsTableAnnotationComposer,
          $$CachedFriendsTableCreateCompanionBuilder,
          $$CachedFriendsTableUpdateCompanionBuilder,
          (
            CachedFriend,
            BaseReferences<_$AppDatabase, $CachedFriendsTable, CachedFriend>,
          ),
          CachedFriend,
          PrefetchHooks Function()
        > {
  $$CachedFriendsTableTableManager(_$AppDatabase db, $CachedFriendsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFriendsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFriendsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFriendsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFriendsCompanion(
                ownerId: ownerId,
                userId: userId,
                username: username,
                displayName: displayName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String userId,
                required String username,
                required String displayName,
                Value<int> rowid = const Value.absent(),
              }) => CachedFriendsCompanion.insert(
                ownerId: ownerId,
                userId: userId,
                username: username,
                displayName: displayName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFriendsTable, CachedFriend>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedFriendsTable,
                    CachedFriend
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFriendsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFriendsTable,
      CachedFriend,
      $$CachedFriendsTableFilterComposer,
      $$CachedFriendsTableOrderingComposer,
      $$CachedFriendsTableAnnotationComposer,
      $$CachedFriendsTableCreateCompanionBuilder,
      $$CachedFriendsTableUpdateCompanionBuilder,
      (
        CachedFriend,
        BaseReferences<_$AppDatabase, $CachedFriendsTable, CachedFriend>,
      ),
      CachedFriend,
      PrefetchHooks Function()
    >;
typedef $$CachedFriendRequestsTableCreateCompanionBuilder =
    CachedFriendRequestsCompanion Function({
      required String ownerId,
      required String userId,
      required String username,
      required String displayName,
      required bool incoming,
      required int createdAtMicros,
      Value<int> rowid,
    });
typedef $$CachedFriendRequestsTableUpdateCompanionBuilder =
    CachedFriendRequestsCompanion Function({
      Value<String> ownerId,
      Value<String> userId,
      Value<String> username,
      Value<String> displayName,
      Value<bool> incoming,
      Value<int> createdAtMicros,
      Value<int> rowid,
    });

class $$CachedFriendRequestsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFriendRequestsTable> {
  $$CachedFriendRequestsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get incoming => $composableBuilder(
    column: $table.incoming,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFriendRequestsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFriendRequestsTable> {
  $$CachedFriendRequestsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get incoming => $composableBuilder(
    column: $table.incoming,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFriendRequestsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFriendRequestsTable> {
  $$CachedFriendRequestsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get incoming =>
      $composableBuilder(column: $table.incoming, builder: (column) => column);

  GeneratedColumn<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => column,
  );
}

class $$CachedFriendRequestsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFriendRequestsTable,
          CachedFriendRequest,
          $$CachedFriendRequestsTableFilterComposer,
          $$CachedFriendRequestsTableOrderingComposer,
          $$CachedFriendRequestsTableAnnotationComposer,
          $$CachedFriendRequestsTableCreateCompanionBuilder,
          $$CachedFriendRequestsTableUpdateCompanionBuilder,
          (
            CachedFriendRequest,
            BaseReferences<
              _$AppDatabase,
              $CachedFriendRequestsTable,
              CachedFriendRequest
            >,
          ),
          CachedFriendRequest,
          PrefetchHooks Function()
        > {
  $$CachedFriendRequestsTableTableManager(
    _$AppDatabase db,
    $CachedFriendRequestsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFriendRequestsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFriendRequestsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedFriendRequestsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<bool> incoming = const Value.absent(),
                Value<int> createdAtMicros = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFriendRequestsCompanion(
                ownerId: ownerId,
                userId: userId,
                username: username,
                displayName: displayName,
                incoming: incoming,
                createdAtMicros: createdAtMicros,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String userId,
                required String username,
                required String displayName,
                required bool incoming,
                required int createdAtMicros,
                Value<int> rowid = const Value.absent(),
              }) => CachedFriendRequestsCompanion.insert(
                ownerId: ownerId,
                userId: userId,
                username: username,
                displayName: displayName,
                incoming: incoming,
                createdAtMicros: createdAtMicros,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFriendRequestsTable, CachedFriendRequest>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedFriendRequestsTable,
                    CachedFriendRequest
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFriendRequestsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFriendRequestsTable,
      CachedFriendRequest,
      $$CachedFriendRequestsTableFilterComposer,
      $$CachedFriendRequestsTableOrderingComposer,
      $$CachedFriendRequestsTableAnnotationComposer,
      $$CachedFriendRequestsTableCreateCompanionBuilder,
      $$CachedFriendRequestsTableUpdateCompanionBuilder,
      (
        CachedFriendRequest,
        BaseReferences<
          _$AppDatabase,
          $CachedFriendRequestsTable,
          CachedFriendRequest
        >,
      ),
      CachedFriendRequest,
      PrefetchHooks Function()
    >;
typedef $$FriendsSyncsTableCreateCompanionBuilder =
    FriendsSyncsCompanion Function({required String ownerId, Value<int> rowid});
typedef $$FriendsSyncsTableUpdateCompanionBuilder =
    FriendsSyncsCompanion Function({Value<String> ownerId, Value<int> rowid});

class $$FriendsSyncsTableFilterComposer
    extends Composer<_$AppDatabase, $FriendsSyncsTable> {
  $$FriendsSyncsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FriendsSyncsTableOrderingComposer
    extends Composer<_$AppDatabase, $FriendsSyncsTable> {
  $$FriendsSyncsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FriendsSyncsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FriendsSyncsTable> {
  $$FriendsSyncsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);
}

class $$FriendsSyncsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FriendsSyncsTable,
          FriendsSync,
          $$FriendsSyncsTableFilterComposer,
          $$FriendsSyncsTableOrderingComposer,
          $$FriendsSyncsTableAnnotationComposer,
          $$FriendsSyncsTableCreateCompanionBuilder,
          $$FriendsSyncsTableUpdateCompanionBuilder,
          (
            FriendsSync,
            BaseReferences<_$AppDatabase, $FriendsSyncsTable, FriendsSync>,
          ),
          FriendsSync,
          PrefetchHooks Function()
        > {
  $$FriendsSyncsTableTableManager(_$AppDatabase db, $FriendsSyncsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FriendsSyncsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FriendsSyncsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FriendsSyncsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> ownerId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => FriendsSyncsCompanion(ownerId: ownerId, rowid: rowid),
          createCompanionCallback: ({
            required String ownerId,
            Value<int> rowid = const Value.absent(),
          }) => FriendsSyncsCompanion.insert(ownerId: ownerId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FriendsSyncsTable, FriendsSync>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FriendsSyncsTable,
                    FriendsSync
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FriendsSyncsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FriendsSyncsTable,
      FriendsSync,
      $$FriendsSyncsTableFilterComposer,
      $$FriendsSyncsTableOrderingComposer,
      $$FriendsSyncsTableAnnotationComposer,
      $$FriendsSyncsTableCreateCompanionBuilder,
      $$FriendsSyncsTableUpdateCompanionBuilder,
      (
        FriendsSync,
        BaseReferences<_$AppDatabase, $FriendsSyncsTable, FriendsSync>,
      ),
      FriendsSync,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CompletedAccountsTableTableManager get completedAccounts =>
      $$CompletedAccountsTableTableManager(_db, _db.completedAccounts);
  $$CachedProfilesTableTableManager get cachedProfiles =>
      $$CachedProfilesTableTableManager(_db, _db.cachedProfiles);
  $$CachedFriendsTableTableManager get cachedFriends =>
      $$CachedFriendsTableTableManager(_db, _db.cachedFriends);
  $$CachedFriendRequestsTableTableManager get cachedFriendRequests =>
      $$CachedFriendRequestsTableTableManager(_db, _db.cachedFriendRequests);
  $$FriendsSyncsTableTableManager get friendsSyncs =>
      $$FriendsSyncsTableTableManager(_db, _db.friendsSyncs);
}
