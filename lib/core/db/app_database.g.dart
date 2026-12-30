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

class $ConversationsTable extends Conversations
    with TableInfo<$ConversationsTable, ConversationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peerIdMeta = const VerificationMeta('peerId');
  @override
  late final GeneratedColumn<String> peerId = GeneratedColumn<String>(
    'peer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedSeqMeta = const VerificationMeta(
    'syncedSeq',
  );
  @override
  late final GeneratedColumn<int> syncedSeq = GeneratedColumn<int>(
    'synced_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _peerNameMeta = const VerificationMeta(
    'peerName',
  );
  @override
  late final GeneratedColumn<String> peerName = GeneratedColumn<String>(
    'peer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _peerUsernameMeta = const VerificationMeta(
    'peerUsername',
  );
  @override
  late final GeneratedColumn<String> peerUsername = GeneratedColumn<String>(
    'peer_username',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readSeqMeta = const VerificationMeta(
    'readSeq',
  );
  @override
  late final GeneratedColumn<int> readSeq = GeneratedColumn<int>(
    'read_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _unreadCountMeta = const VerificationMeta(
    'unreadCount',
  );
  @override
  late final GeneratedColumn<int> unreadCount = GeneratedColumn<int>(
    'unread_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _peerReadSeqMeta = const VerificationMeta(
    'peerReadSeq',
  );
  @override
  late final GeneratedColumn<int> peerReadSeq = GeneratedColumn<int>(
    'peer_read_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerId,
    id,
    peerId,
    syncedSeq,
    peerName,
    peerUsername,
    readSeq,
    unreadCount,
    peerReadSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversationRow> instance, {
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
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('peer_id')) {
      context.handle(
        _peerIdMeta,
        peerId.isAcceptableOrUnknown(data['peer_id']!, _peerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_peerIdMeta);
    }
    if (data.containsKey('synced_seq')) {
      context.handle(
        _syncedSeqMeta,
        syncedSeq.isAcceptableOrUnknown(data['synced_seq']!, _syncedSeqMeta),
      );
    }
    if (data.containsKey('peer_name')) {
      context.handle(
        _peerNameMeta,
        peerName.isAcceptableOrUnknown(data['peer_name']!, _peerNameMeta),
      );
    }
    if (data.containsKey('peer_username')) {
      context.handle(
        _peerUsernameMeta,
        peerUsername.isAcceptableOrUnknown(
          data['peer_username']!,
          _peerUsernameMeta,
        ),
      );
    }
    if (data.containsKey('read_seq')) {
      context.handle(
        _readSeqMeta,
        readSeq.isAcceptableOrUnknown(data['read_seq']!, _readSeqMeta),
      );
    }
    if (data.containsKey('unread_count')) {
      context.handle(
        _unreadCountMeta,
        unreadCount.isAcceptableOrUnknown(
          data['unread_count']!,
          _unreadCountMeta,
        ),
      );
    }
    if (data.containsKey('peer_read_seq')) {
      context.handle(
        _peerReadSeqMeta,
        peerReadSeq.isAcceptableOrUnknown(
          data['peer_read_seq']!,
          _peerReadSeqMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerId, id};
  @override
  ConversationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversationRow(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      peerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_id'],
      )!,
      syncedSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}synced_seq'],
      )!,
      peerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_name'],
      ),
      peerUsername: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_username'],
      ),
      readSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_seq'],
      )!,
      unreadCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unread_count'],
      )!,
      peerReadSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}peer_read_seq'],
      )!,
    );
  }

  @override
  $ConversationsTable createAlias(String alias) {
    return $ConversationsTable(attachedDatabase, alias);
  }
}

class ConversationRow extends DataClass implements Insertable<ConversationRow> {
  final String ownerId;

  /// Derived from the two user IDs (Q69).
  final String id;
  final String peerId;

  /// The newest sequence number with everything before it fetched. A message
  /// sent from here may be cached above it, over messages not yet fetched.
  final int syncedSeq;

  /// The partner's display name, kept for someone who is not a friend (Q79).
  final String? peerName;

  /// The partner's username, kept like [peerName] (Q81). Null on a row cached
  /// before the column, until it is next fetched.
  final String? peerUsername;

  /// The highest the server has confirmed as this account's read pointer from
  /// this device, so that only what raises it is sent (Q66).
  final int readSeq;

  /// How many of the partner's messages are above the account's read pointer,
  /// as the server counts them.
  final int unreadCount;

  /// The partner's read pointer as last fetched: how far they have read
  /// (Q23). 0 until they have read something.
  final int peerReadSeq;
  const ConversationRow({
    required this.ownerId,
    required this.id,
    required this.peerId,
    required this.syncedSeq,
    this.peerName,
    this.peerUsername,
    required this.readSeq,
    required this.unreadCount,
    required this.peerReadSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['id'] = Variable<String>(id);
    map['peer_id'] = Variable<String>(peerId);
    map['synced_seq'] = Variable<int>(syncedSeq);
    if (!nullToAbsent || peerName != null) {
      map['peer_name'] = Variable<String>(peerName);
    }
    if (!nullToAbsent || peerUsername != null) {
      map['peer_username'] = Variable<String>(peerUsername);
    }
    map['read_seq'] = Variable<int>(readSeq);
    map['unread_count'] = Variable<int>(unreadCount);
    map['peer_read_seq'] = Variable<int>(peerReadSeq);
    return map;
  }

  ConversationsCompanion toCompanion(bool nullToAbsent) {
    return ConversationsCompanion(
      ownerId: Value(ownerId),
      id: Value(id),
      peerId: Value(peerId),
      syncedSeq: Value(syncedSeq),
      peerName: peerName == null && nullToAbsent
          ? const Value.absent()
          : Value(peerName),
      peerUsername: peerUsername == null && nullToAbsent
          ? const Value.absent()
          : Value(peerUsername),
      readSeq: Value(readSeq),
      unreadCount: Value(unreadCount),
      peerReadSeq: Value(peerReadSeq),
    );
  }

  factory ConversationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversationRow(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      id: serializer.fromJson<String>(json['id']),
      peerId: serializer.fromJson<String>(json['peerId']),
      syncedSeq: serializer.fromJson<int>(json['syncedSeq']),
      peerName: serializer.fromJson<String?>(json['peerName']),
      peerUsername: serializer.fromJson<String?>(json['peerUsername']),
      readSeq: serializer.fromJson<int>(json['readSeq']),
      unreadCount: serializer.fromJson<int>(json['unreadCount']),
      peerReadSeq: serializer.fromJson<int>(json['peerReadSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'id': serializer.toJson<String>(id),
      'peerId': serializer.toJson<String>(peerId),
      'syncedSeq': serializer.toJson<int>(syncedSeq),
      'peerName': serializer.toJson<String?>(peerName),
      'peerUsername': serializer.toJson<String?>(peerUsername),
      'readSeq': serializer.toJson<int>(readSeq),
      'unreadCount': serializer.toJson<int>(unreadCount),
      'peerReadSeq': serializer.toJson<int>(peerReadSeq),
    };
  }

  ConversationRow copyWith({
    String? ownerId,
    String? id,
    String? peerId,
    int? syncedSeq,
    Value<String?> peerName = const Value.absent(),
    Value<String?> peerUsername = const Value.absent(),
    int? readSeq,
    int? unreadCount,
    int? peerReadSeq,
  }) => ConversationRow(
    ownerId: ownerId ?? this.ownerId,
    id: id ?? this.id,
    peerId: peerId ?? this.peerId,
    syncedSeq: syncedSeq ?? this.syncedSeq,
    peerName: peerName.present ? peerName.value : this.peerName,
    peerUsername: peerUsername.present ? peerUsername.value : this.peerUsername,
    readSeq: readSeq ?? this.readSeq,
    unreadCount: unreadCount ?? this.unreadCount,
    peerReadSeq: peerReadSeq ?? this.peerReadSeq,
  );
  ConversationRow copyWithCompanion(ConversationsCompanion data) {
    return ConversationRow(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      id: data.id.present ? data.id.value : this.id,
      peerId: data.peerId.present ? data.peerId.value : this.peerId,
      syncedSeq: data.syncedSeq.present ? data.syncedSeq.value : this.syncedSeq,
      peerName: data.peerName.present ? data.peerName.value : this.peerName,
      peerUsername: data.peerUsername.present
          ? data.peerUsername.value
          : this.peerUsername,
      readSeq: data.readSeq.present ? data.readSeq.value : this.readSeq,
      unreadCount: data.unreadCount.present
          ? data.unreadCount.value
          : this.unreadCount,
      peerReadSeq: data.peerReadSeq.present
          ? data.peerReadSeq.value
          : this.peerReadSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversationRow(')
          ..write('ownerId: $ownerId, ')
          ..write('id: $id, ')
          ..write('peerId: $peerId, ')
          ..write('syncedSeq: $syncedSeq, ')
          ..write('peerName: $peerName, ')
          ..write('peerUsername: $peerUsername, ')
          ..write('readSeq: $readSeq, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('peerReadSeq: $peerReadSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    id,
    peerId,
    syncedSeq,
    peerName,
    peerUsername,
    readSeq,
    unreadCount,
    peerReadSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversationRow &&
          other.ownerId == this.ownerId &&
          other.id == this.id &&
          other.peerId == this.peerId &&
          other.syncedSeq == this.syncedSeq &&
          other.peerName == this.peerName &&
          other.peerUsername == this.peerUsername &&
          other.readSeq == this.readSeq &&
          other.unreadCount == this.unreadCount &&
          other.peerReadSeq == this.peerReadSeq);
}

class ConversationsCompanion extends UpdateCompanion<ConversationRow> {
  final Value<String> ownerId;
  final Value<String> id;
  final Value<String> peerId;
  final Value<int> syncedSeq;
  final Value<String?> peerName;
  final Value<String?> peerUsername;
  final Value<int> readSeq;
  final Value<int> unreadCount;
  final Value<int> peerReadSeq;
  final Value<int> rowid;
  const ConversationsCompanion({
    this.ownerId = const Value.absent(),
    this.id = const Value.absent(),
    this.peerId = const Value.absent(),
    this.syncedSeq = const Value.absent(),
    this.peerName = const Value.absent(),
    this.peerUsername = const Value.absent(),
    this.readSeq = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.peerReadSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversationsCompanion.insert({
    required String ownerId,
    required String id,
    required String peerId,
    this.syncedSeq = const Value.absent(),
    this.peerName = const Value.absent(),
    this.peerUsername = const Value.absent(),
    this.readSeq = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.peerReadSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       id = Value(id),
       peerId = Value(peerId);
  static Insertable<ConversationRow> custom({
    Expression<String>? ownerId,
    Expression<String>? id,
    Expression<String>? peerId,
    Expression<int>? syncedSeq,
    Expression<String>? peerName,
    Expression<String>? peerUsername,
    Expression<int>? readSeq,
    Expression<int>? unreadCount,
    Expression<int>? peerReadSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (id != null) 'id': id,
      if (peerId != null) 'peer_id': peerId,
      if (syncedSeq != null) 'synced_seq': syncedSeq,
      if (peerName != null) 'peer_name': peerName,
      if (peerUsername != null) 'peer_username': peerUsername,
      if (readSeq != null) 'read_seq': readSeq,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (peerReadSeq != null) 'peer_read_seq': peerReadSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversationsCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? id,
    Value<String>? peerId,
    Value<int>? syncedSeq,
    Value<String?>? peerName,
    Value<String?>? peerUsername,
    Value<int>? readSeq,
    Value<int>? unreadCount,
    Value<int>? peerReadSeq,
    Value<int>? rowid,
  }) {
    return ConversationsCompanion(
      ownerId: ownerId ?? this.ownerId,
      id: id ?? this.id,
      peerId: peerId ?? this.peerId,
      syncedSeq: syncedSeq ?? this.syncedSeq,
      peerName: peerName ?? this.peerName,
      peerUsername: peerUsername ?? this.peerUsername,
      readSeq: readSeq ?? this.readSeq,
      unreadCount: unreadCount ?? this.unreadCount,
      peerReadSeq: peerReadSeq ?? this.peerReadSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (peerId.present) {
      map['peer_id'] = Variable<String>(peerId.value);
    }
    if (syncedSeq.present) {
      map['synced_seq'] = Variable<int>(syncedSeq.value);
    }
    if (peerName.present) {
      map['peer_name'] = Variable<String>(peerName.value);
    }
    if (peerUsername.present) {
      map['peer_username'] = Variable<String>(peerUsername.value);
    }
    if (readSeq.present) {
      map['read_seq'] = Variable<int>(readSeq.value);
    }
    if (unreadCount.present) {
      map['unread_count'] = Variable<int>(unreadCount.value);
    }
    if (peerReadSeq.present) {
      map['peer_read_seq'] = Variable<int>(peerReadSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('id: $id, ')
          ..write('peerId: $peerId, ')
          ..write('syncedSeq: $syncedSeq, ')
          ..write('peerName: $peerName, ')
          ..write('peerUsername: $peerUsername, ')
          ..write('readSeq: $readSeq, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('peerReadSeq: $peerReadSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessagesTable extends Messages
    with TableInfo<$MessagesTable, MessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderIdMeta = const VerificationMeta(
    'senderId',
  );
  @override
  late final GeneratedColumn<String> senderId = GeneratedColumn<String>(
    'sender_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    id,
    conversationId,
    senderId,
    seq,
    body,
    createdAtMicros,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageRow> instance, {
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
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('sender_id')) {
      context.handle(
        _senderIdMeta,
        senderId.isAcceptableOrUnknown(data['sender_id']!, _senderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_senderIdMeta);
    }
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    } else if (isInserting) {
      context.missing(_seqMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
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
  Set<GeneratedColumn> get $primaryKey => {ownerId, id};
  @override
  MessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageRow(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      senderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_id'],
      )!,
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      createdAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_micros'],
      )!,
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class MessageRow extends DataClass implements Insertable<MessageRow> {
  final String ownerId;
  final String id;
  final String conversationId;
  final String senderId;

  /// The server's order within the conversation (Q20).
  final int seq;
  final String body;

  /// When the server received it, as an integer to keep the fraction of a
  /// second.
  final int createdAtMicros;
  const MessageRow({
    required this.ownerId,
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.seq,
    required this.body,
    required this.createdAtMicros,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<String>(conversationId);
    map['sender_id'] = Variable<String>(senderId);
    map['seq'] = Variable<int>(seq);
    map['body'] = Variable<String>(body);
    map['created_at_micros'] = Variable<int>(createdAtMicros);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      ownerId: Value(ownerId),
      id: Value(id),
      conversationId: Value(conversationId),
      senderId: Value(senderId),
      seq: Value(seq),
      body: Value(body),
      createdAtMicros: Value(createdAtMicros),
    );
  }

  factory MessageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageRow(
      ownerId: serializer.fromJson<String>(json['ownerId']),
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      senderId: serializer.fromJson<String>(json['senderId']),
      seq: serializer.fromJson<int>(json['seq']),
      body: serializer.fromJson<String>(json['body']),
      createdAtMicros: serializer.fromJson<int>(json['createdAtMicros']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerId': serializer.toJson<String>(ownerId),
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<String>(conversationId),
      'senderId': serializer.toJson<String>(senderId),
      'seq': serializer.toJson<int>(seq),
      'body': serializer.toJson<String>(body),
      'createdAtMicros': serializer.toJson<int>(createdAtMicros),
    };
  }

  MessageRow copyWith({
    String? ownerId,
    String? id,
    String? conversationId,
    String? senderId,
    int? seq,
    String? body,
    int? createdAtMicros,
  }) => MessageRow(
    ownerId: ownerId ?? this.ownerId,
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    senderId: senderId ?? this.senderId,
    seq: seq ?? this.seq,
    body: body ?? this.body,
    createdAtMicros: createdAtMicros ?? this.createdAtMicros,
  );
  MessageRow copyWithCompanion(MessagesCompanion data) {
    return MessageRow(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      senderId: data.senderId.present ? data.senderId.value : this.senderId,
      seq: data.seq.present ? data.seq.value : this.seq,
      body: data.body.present ? data.body.value : this.body,
      createdAtMicros: data.createdAtMicros.present
          ? data.createdAtMicros.value
          : this.createdAtMicros,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageRow(')
          ..write('ownerId: $ownerId, ')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('senderId: $senderId, ')
          ..write('seq: $seq, ')
          ..write('body: $body, ')
          ..write('createdAtMicros: $createdAtMicros')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerId,
    id,
    conversationId,
    senderId,
    seq,
    body,
    createdAtMicros,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageRow &&
          other.ownerId == this.ownerId &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.senderId == this.senderId &&
          other.seq == this.seq &&
          other.body == this.body &&
          other.createdAtMicros == this.createdAtMicros);
}

class MessagesCompanion extends UpdateCompanion<MessageRow> {
  final Value<String> ownerId;
  final Value<String> id;
  final Value<String> conversationId;
  final Value<String> senderId;
  final Value<int> seq;
  final Value<String> body;
  final Value<int> createdAtMicros;
  final Value<int> rowid;
  const MessagesCompanion({
    this.ownerId = const Value.absent(),
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.senderId = const Value.absent(),
    this.seq = const Value.absent(),
    this.body = const Value.absent(),
    this.createdAtMicros = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String ownerId,
    required String id,
    required String conversationId,
    required String senderId,
    required int seq,
    required String body,
    required int createdAtMicros,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId),
       id = Value(id),
       conversationId = Value(conversationId),
       senderId = Value(senderId),
       seq = Value(seq),
       body = Value(body),
       createdAtMicros = Value(createdAtMicros);
  static Insertable<MessageRow> custom({
    Expression<String>? ownerId,
    Expression<String>? id,
    Expression<String>? conversationId,
    Expression<String>? senderId,
    Expression<int>? seq,
    Expression<String>? body,
    Expression<int>? createdAtMicros,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (senderId != null) 'sender_id': senderId,
      if (seq != null) 'seq': seq,
      if (body != null) 'body': body,
      if (createdAtMicros != null) 'created_at_micros': createdAtMicros,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? ownerId,
    Value<String>? id,
    Value<String>? conversationId,
    Value<String>? senderId,
    Value<int>? seq,
    Value<String>? body,
    Value<int>? createdAtMicros,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      ownerId: ownerId ?? this.ownerId,
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      seq: seq ?? this.seq,
      body: body ?? this.body,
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
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (senderId.present) {
      map['sender_id'] = Variable<String>(senderId.value);
    }
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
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
    return (StringBuffer('MessagesCompanion(')
          ..write('ownerId: $ownerId, ')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('senderId: $senderId, ')
          ..write('seq: $seq, ')
          ..write('body: $body, ')
          ..write('createdAtMicros: $createdAtMicros, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxMessagesTable extends OutboxMessages
    with TableInfo<$OutboxMessagesTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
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
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _failedMeta = const VerificationMeta('failed');
  @override
  late final GeneratedColumn<bool> failed = GeneratedColumn<bool>(
    'failed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("failed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    position,
    ownerId,
    id,
    conversationId,
    body,
    createdAtMicros,
    failed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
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
    if (data.containsKey('failed')) {
      context.handle(
        _failedMeta,
        failed.isAcceptableOrUnknown(data['failed']!, _failedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {position};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, id},
  ];
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      createdAtMicros: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_micros'],
      )!,
      failed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}failed'],
      )!,
    );
  }

  @override
  $OutboxMessagesTable createAlias(String alias) {
    return $OutboxMessagesTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  /// The order of writing, which the clock cannot give if it is set back.
  final int position;
  final String ownerId;

  /// Generated here and sent unchanged on every attempt (Q18).
  final String id;
  final String conversationId;
  final String body;

  /// When it was written, by this device's clock.
  final int createdAtMicros;

  /// Rejected by the server for good, so never sent again (Q31).
  final bool failed;
  const OutboxRow({
    required this.position,
    required this.ownerId,
    required this.id,
    required this.conversationId,
    required this.body,
    required this.createdAtMicros,
    required this.failed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['position'] = Variable<int>(position);
    map['owner_id'] = Variable<String>(ownerId);
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<String>(conversationId);
    map['body'] = Variable<String>(body);
    map['created_at_micros'] = Variable<int>(createdAtMicros);
    map['failed'] = Variable<bool>(failed);
    return map;
  }

  OutboxMessagesCompanion toCompanion(bool nullToAbsent) {
    return OutboxMessagesCompanion(
      position: Value(position),
      ownerId: Value(ownerId),
      id: Value(id),
      conversationId: Value(conversationId),
      body: Value(body),
      createdAtMicros: Value(createdAtMicros),
      failed: Value(failed),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      position: serializer.fromJson<int>(json['position']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      body: serializer.fromJson<String>(json['body']),
      createdAtMicros: serializer.fromJson<int>(json['createdAtMicros']),
      failed: serializer.fromJson<bool>(json['failed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'position': serializer.toJson<int>(position),
      'ownerId': serializer.toJson<String>(ownerId),
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<String>(conversationId),
      'body': serializer.toJson<String>(body),
      'createdAtMicros': serializer.toJson<int>(createdAtMicros),
      'failed': serializer.toJson<bool>(failed),
    };
  }

  OutboxRow copyWith({
    int? position,
    String? ownerId,
    String? id,
    String? conversationId,
    String? body,
    int? createdAtMicros,
    bool? failed,
  }) => OutboxRow(
    position: position ?? this.position,
    ownerId: ownerId ?? this.ownerId,
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    body: body ?? this.body,
    createdAtMicros: createdAtMicros ?? this.createdAtMicros,
    failed: failed ?? this.failed,
  );
  OutboxRow copyWithCompanion(OutboxMessagesCompanion data) {
    return OutboxRow(
      position: data.position.present ? data.position.value : this.position,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      body: data.body.present ? data.body.value : this.body,
      createdAtMicros: data.createdAtMicros.present
          ? data.createdAtMicros.value
          : this.createdAtMicros,
      failed: data.failed.present ? data.failed.value : this.failed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('position: $position, ')
          ..write('ownerId: $ownerId, ')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('body: $body, ')
          ..write('createdAtMicros: $createdAtMicros, ')
          ..write('failed: $failed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    position,
    ownerId,
    id,
    conversationId,
    body,
    createdAtMicros,
    failed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.position == this.position &&
          other.ownerId == this.ownerId &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.body == this.body &&
          other.createdAtMicros == this.createdAtMicros &&
          other.failed == this.failed);
}

class OutboxMessagesCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> position;
  final Value<String> ownerId;
  final Value<String> id;
  final Value<String> conversationId;
  final Value<String> body;
  final Value<int> createdAtMicros;
  final Value<bool> failed;
  const OutboxMessagesCompanion({
    this.position = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.body = const Value.absent(),
    this.createdAtMicros = const Value.absent(),
    this.failed = const Value.absent(),
  });
  OutboxMessagesCompanion.insert({
    this.position = const Value.absent(),
    required String ownerId,
    required String id,
    required String conversationId,
    required String body,
    required int createdAtMicros,
    this.failed = const Value.absent(),
  }) : ownerId = Value(ownerId),
       id = Value(id),
       conversationId = Value(conversationId),
       body = Value(body),
       createdAtMicros = Value(createdAtMicros);
  static Insertable<OutboxRow> custom({
    Expression<int>? position,
    Expression<String>? ownerId,
    Expression<String>? id,
    Expression<String>? conversationId,
    Expression<String>? body,
    Expression<int>? createdAtMicros,
    Expression<bool>? failed,
  }) {
    return RawValuesInsertable({
      if (position != null) 'position': position,
      if (ownerId != null) 'owner_id': ownerId,
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (body != null) 'body': body,
      if (createdAtMicros != null) 'created_at_micros': createdAtMicros,
      if (failed != null) 'failed': failed,
    });
  }

  OutboxMessagesCompanion copyWith({
    Value<int>? position,
    Value<String>? ownerId,
    Value<String>? id,
    Value<String>? conversationId,
    Value<String>? body,
    Value<int>? createdAtMicros,
    Value<bool>? failed,
  }) {
    return OutboxMessagesCompanion(
      position: position ?? this.position,
      ownerId: ownerId ?? this.ownerId,
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      body: body ?? this.body,
      createdAtMicros: createdAtMicros ?? this.createdAtMicros,
      failed: failed ?? this.failed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (createdAtMicros.present) {
      map['created_at_micros'] = Variable<int>(createdAtMicros.value);
    }
    if (failed.present) {
      map['failed'] = Variable<bool>(failed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxMessagesCompanion(')
          ..write('position: $position, ')
          ..write('ownerId: $ownerId, ')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('body: $body, ')
          ..write('createdAtMicros: $createdAtMicros, ')
          ..write('failed: $failed')
          ..write(')'))
        .toString();
  }
}

class $ChatsSyncsTable extends ChatsSyncs
    with TableInfo<$ChatsSyncsTable, ChatsSync> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatsSyncsTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'chats_syncs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatsSync> instance, {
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
  ChatsSync map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatsSync(
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
    );
  }

  @override
  $ChatsSyncsTable createAlias(String alias) {
    return $ChatsSyncsTable(attachedDatabase, alias);
  }
}

class ChatsSync extends DataClass implements Insertable<ChatsSync> {
  final String ownerId;
  const ChatsSync({required this.ownerId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_id'] = Variable<String>(ownerId);
    return map;
  }

  ChatsSyncsCompanion toCompanion(bool nullToAbsent) {
    return ChatsSyncsCompanion(ownerId: Value(ownerId));
  }

  factory ChatsSync.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatsSync(ownerId: serializer.fromJson<String>(json['ownerId']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'ownerId': serializer.toJson<String>(ownerId)};
  }

  ChatsSync copyWith({String? ownerId}) =>
      ChatsSync(ownerId: ownerId ?? this.ownerId);
  ChatsSync copyWithCompanion(ChatsSyncsCompanion data) {
    return ChatsSync(
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatsSync(')
          ..write('ownerId: $ownerId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => ownerId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatsSync && other.ownerId == this.ownerId);
}

class ChatsSyncsCompanion extends UpdateCompanion<ChatsSync> {
  final Value<String> ownerId;
  final Value<int> rowid;
  const ChatsSyncsCompanion({
    this.ownerId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatsSyncsCompanion.insert({
    required String ownerId,
    this.rowid = const Value.absent(),
  }) : ownerId = Value(ownerId);
  static Insertable<ChatsSync> custom({
    Expression<String>? ownerId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerId != null) 'owner_id': ownerId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatsSyncsCompanion copyWith({Value<String>? ownerId, Value<int>? rowid}) {
    return ChatsSyncsCompanion(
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
    return (StringBuffer('ChatsSyncsCompanion(')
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
  late final $ConversationsTable conversations = $ConversationsTable(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $OutboxMessagesTable outboxMessages = $OutboxMessagesTable(this);
  late final $ChatsSyncsTable chatsSyncs = $ChatsSyncsTable(this);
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
    conversations,
    messages,
    outboxMessages,
    chatsSyncs,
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
typedef $$ConversationsTableCreateCompanionBuilder =
    ConversationsCompanion Function({
      required String ownerId,
      required String id,
      required String peerId,
      Value<int> syncedSeq,
      Value<String?> peerName,
      Value<String?> peerUsername,
      Value<int> readSeq,
      Value<int> unreadCount,
      Value<int> peerReadSeq,
      Value<int> rowid,
    });
typedef $$ConversationsTableUpdateCompanionBuilder =
    ConversationsCompanion Function({
      Value<String> ownerId,
      Value<String> id,
      Value<String> peerId,
      Value<int> syncedSeq,
      Value<String?> peerName,
      Value<String?> peerUsername,
      Value<int> readSeq,
      Value<int> unreadCount,
      Value<int> peerReadSeq,
      Value<int> rowid,
    });

class $$ConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableFilterComposer({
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

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerId => $composableBuilder(
    column: $table.peerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncedSeq => $composableBuilder(
    column: $table.syncedSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerName => $composableBuilder(
    column: $table.peerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerUsername => $composableBuilder(
    column: $table.peerUsername,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readSeq => $composableBuilder(
    column: $table.readSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get peerReadSeq => $composableBuilder(
    column: $table.peerReadSeq,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableOrderingComposer({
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

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerId => $composableBuilder(
    column: $table.peerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncedSeq => $composableBuilder(
    column: $table.syncedSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerName => $composableBuilder(
    column: $table.peerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerUsername => $composableBuilder(
    column: $table.peerUsername,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readSeq => $composableBuilder(
    column: $table.readSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get peerReadSeq => $composableBuilder(
    column: $table.peerReadSeq,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get peerId =>
      $composableBuilder(column: $table.peerId, builder: (column) => column);

  GeneratedColumn<int> get syncedSeq =>
      $composableBuilder(column: $table.syncedSeq, builder: (column) => column);

  GeneratedColumn<String> get peerName =>
      $composableBuilder(column: $table.peerName, builder: (column) => column);

  GeneratedColumn<String> get peerUsername => $composableBuilder(
    column: $table.peerUsername,
    builder: (column) => column,
  );

  GeneratedColumn<int> get readSeq =>
      $composableBuilder(column: $table.readSeq, builder: (column) => column);

  GeneratedColumn<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get peerReadSeq => $composableBuilder(
    column: $table.peerReadSeq,
    builder: (column) => column,
  );
}

class $$ConversationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversationsTable,
          ConversationRow,
          $$ConversationsTableFilterComposer,
          $$ConversationsTableOrderingComposer,
          $$ConversationsTableAnnotationComposer,
          $$ConversationsTableCreateCompanionBuilder,
          $$ConversationsTableUpdateCompanionBuilder,
          (
            ConversationRow,
            BaseReferences<_$AppDatabase, $ConversationsTable, ConversationRow>,
          ),
          ConversationRow,
          PrefetchHooks Function()
        > {
  $$ConversationsTableTableManager(_$AppDatabase db, $ConversationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> peerId = const Value.absent(),
                Value<int> syncedSeq = const Value.absent(),
                Value<String?> peerName = const Value.absent(),
                Value<String?> peerUsername = const Value.absent(),
                Value<int> readSeq = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<int> peerReadSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsCompanion(
                ownerId: ownerId,
                id: id,
                peerId: peerId,
                syncedSeq: syncedSeq,
                peerName: peerName,
                peerUsername: peerUsername,
                readSeq: readSeq,
                unreadCount: unreadCount,
                peerReadSeq: peerReadSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String id,
                required String peerId,
                Value<int> syncedSeq = const Value.absent(),
                Value<String?> peerName = const Value.absent(),
                Value<String?> peerUsername = const Value.absent(),
                Value<int> readSeq = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<int> peerReadSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsCompanion.insert(
                ownerId: ownerId,
                id: id,
                peerId: peerId,
                syncedSeq: syncedSeq,
                peerName: peerName,
                peerUsername: peerUsername,
                readSeq: readSeq,
                unreadCount: unreadCount,
                peerReadSeq: peerReadSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConversationsTable, ConversationRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ConversationsTable,
                    ConversationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConversationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversationsTable,
      ConversationRow,
      $$ConversationsTableFilterComposer,
      $$ConversationsTableOrderingComposer,
      $$ConversationsTableAnnotationComposer,
      $$ConversationsTableCreateCompanionBuilder,
      $$ConversationsTableUpdateCompanionBuilder,
      (
        ConversationRow,
        BaseReferences<_$AppDatabase, $ConversationsTable, ConversationRow>,
      ),
      ConversationRow,
      PrefetchHooks Function()
    >;
typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String ownerId,
  required String id,
  required String conversationId,
  required String senderId,
  required int seq,
  required String body,
  required int createdAtMicros,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> ownerId,
  Value<String> id,
  Value<String> conversationId,
  Value<String> senderId,
  Value<int> seq,
  Value<String> body,
  Value<int> createdAtMicros,
  Value<int> rowid,
});

class $$MessagesTableFilterComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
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

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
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

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderId =>
      $composableBuilder(column: $table.senderId, builder: (column) => column);

  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => column,
  );
}

class $$MessagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MessagesTable,
          MessageRow,
          $$MessagesTableFilterComposer,
          $$MessagesTableOrderingComposer,
          $$MessagesTableAnnotationComposer,
          $$MessagesTableCreateCompanionBuilder,
          $$MessagesTableUpdateCompanionBuilder,
          (
            MessageRow,
            BaseReferences<_$AppDatabase, $MessagesTable, MessageRow>,
          ),
          MessageRow,
          PrefetchHooks Function()
        > {
  $$MessagesTableTableManager(_$AppDatabase db, $MessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<String> senderId = const Value.absent(),
                Value<int> seq = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> createdAtMicros = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                ownerId: ownerId,
                id: id,
                conversationId: conversationId,
                senderId: senderId,
                seq: seq,
                body: body,
                createdAtMicros: createdAtMicros,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ownerId,
                required String id,
                required String conversationId,
                required String senderId,
                required int seq,
                required String body,
                required int createdAtMicros,
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                ownerId: ownerId,
                id: id,
                conversationId: conversationId,
                senderId: senderId,
                seq: seq,
                body: body,
                createdAtMicros: createdAtMicros,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessagesTable, MessageRow>(table),
                  BaseReferences<_$AppDatabase, $MessagesTable, MessageRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MessagesTable,
      MessageRow,
      $$MessagesTableFilterComposer,
      $$MessagesTableOrderingComposer,
      $$MessagesTableAnnotationComposer,
      $$MessagesTableCreateCompanionBuilder,
      $$MessagesTableUpdateCompanionBuilder,
      (MessageRow, BaseReferences<_$AppDatabase, $MessagesTable, MessageRow>),
      MessageRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxMessagesTableCreateCompanionBuilder =
    OutboxMessagesCompanion Function({
      Value<int> position,
      required String ownerId,
      required String id,
      required String conversationId,
      required String body,
      required int createdAtMicros,
      Value<bool> failed,
    });
typedef $$OutboxMessagesTableUpdateCompanionBuilder =
    OutboxMessagesCompanion Function({
      Value<int> position,
      Value<String> ownerId,
      Value<String> id,
      Value<String> conversationId,
      Value<String> body,
      Value<int> createdAtMicros,
      Value<bool> failed,
    });

class $$OutboxMessagesTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxMessagesTable> {
  $$OutboxMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get failed => $composableBuilder(
    column: $table.failed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxMessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxMessagesTable> {
  $$OutboxMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get failed => $composableBuilder(
    column: $table.failed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxMessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxMessagesTable> {
  $$OutboxMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<int> get createdAtMicros => $composableBuilder(
    column: $table.createdAtMicros,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get failed =>
      $composableBuilder(column: $table.failed, builder: (column) => column);
}

class $$OutboxMessagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxMessagesTable,
          OutboxRow,
          $$OutboxMessagesTableFilterComposer,
          $$OutboxMessagesTableOrderingComposer,
          $$OutboxMessagesTableAnnotationComposer,
          $$OutboxMessagesTableCreateCompanionBuilder,
          $$OutboxMessagesTableUpdateCompanionBuilder,
          (
            OutboxRow,
            BaseReferences<_$AppDatabase, $OutboxMessagesTable, OutboxRow>,
          ),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxMessagesTableTableManager(
    _$AppDatabase db,
    $OutboxMessagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> createdAtMicros = const Value.absent(),
                Value<bool> failed = const Value.absent(),
              }) => OutboxMessagesCompanion(
                position: position,
                ownerId: ownerId,
                id: id,
                conversationId: conversationId,
                body: body,
                createdAtMicros: createdAtMicros,
                failed: failed,
              ),
          createCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                required String ownerId,
                required String id,
                required String conversationId,
                required String body,
                required int createdAtMicros,
                Value<bool> failed = const Value.absent(),
              }) => OutboxMessagesCompanion.insert(
                position: position,
                ownerId: ownerId,
                id: id,
                conversationId: conversationId,
                body: body,
                createdAtMicros: createdAtMicros,
                failed: failed,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxMessagesTable, OutboxRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OutboxMessagesTable,
                    OutboxRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxMessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxMessagesTable,
      OutboxRow,
      $$OutboxMessagesTableFilterComposer,
      $$OutboxMessagesTableOrderingComposer,
      $$OutboxMessagesTableAnnotationComposer,
      $$OutboxMessagesTableCreateCompanionBuilder,
      $$OutboxMessagesTableUpdateCompanionBuilder,
      (
        OutboxRow,
        BaseReferences<_$AppDatabase, $OutboxMessagesTable, OutboxRow>,
      ),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$ChatsSyncsTableCreateCompanionBuilder = ChatsSyncsCompanion Function({
  required String ownerId,
  Value<int> rowid,
});
typedef $$ChatsSyncsTableUpdateCompanionBuilder = ChatsSyncsCompanion Function({
  Value<String> ownerId,
  Value<int> rowid,
});

class $$ChatsSyncsTableFilterComposer
    extends Composer<_$AppDatabase, $ChatsSyncsTable> {
  $$ChatsSyncsTableFilterComposer({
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

class $$ChatsSyncsTableOrderingComposer
    extends Composer<_$AppDatabase, $ChatsSyncsTable> {
  $$ChatsSyncsTableOrderingComposer({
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

class $$ChatsSyncsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChatsSyncsTable> {
  $$ChatsSyncsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);
}

class $$ChatsSyncsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChatsSyncsTable,
          ChatsSync,
          $$ChatsSyncsTableFilterComposer,
          $$ChatsSyncsTableOrderingComposer,
          $$ChatsSyncsTableAnnotationComposer,
          $$ChatsSyncsTableCreateCompanionBuilder,
          $$ChatsSyncsTableUpdateCompanionBuilder,
          (
            ChatsSync,
            BaseReferences<_$AppDatabase, $ChatsSyncsTable, ChatsSync>,
          ),
          ChatsSync,
          PrefetchHooks Function()
        > {
  $$ChatsSyncsTableTableManager(_$AppDatabase db, $ChatsSyncsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatsSyncsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatsSyncsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatsSyncsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> ownerId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ChatsSyncsCompanion(ownerId: ownerId, rowid: rowid),
          createCompanionCallback: ({
            required String ownerId,
            Value<int> rowid = const Value.absent(),
          }) => ChatsSyncsCompanion.insert(ownerId: ownerId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatsSyncsTable, ChatsSync>(table),
                  BaseReferences<_$AppDatabase, $ChatsSyncsTable, ChatsSync>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ChatsSyncsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChatsSyncsTable,
      ChatsSync,
      $$ChatsSyncsTableFilterComposer,
      $$ChatsSyncsTableOrderingComposer,
      $$ChatsSyncsTableAnnotationComposer,
      $$ChatsSyncsTableCreateCompanionBuilder,
      $$ChatsSyncsTableUpdateCompanionBuilder,
      (ChatsSync, BaseReferences<_$AppDatabase, $ChatsSyncsTable, ChatsSync>),
      ChatsSync,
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
  $$ConversationsTableTableManager get conversations =>
      $$ConversationsTableTableManager(_db, _db.conversations);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$OutboxMessagesTableTableManager get outboxMessages =>
      $$OutboxMessagesTableTableManager(_db, _db.outboxMessages);
  $$ChatsSyncsTableTableManager get chatsSyncs =>
      $$ChatsSyncsTableTableManager(_db, _db.chatsSyncs);
}
