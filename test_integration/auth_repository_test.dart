// The auth repository's calls against the local Supabase stack. Not part
// of `flutter test`; run it with `./tool/integration_test.sh`.
import 'dart:convert';
import 'dart:io';

import 'package:chat_app/auth/data/auth_repository.dart';
import 'package:chat_app/core/connectivity/connectivity_repository.dart';
import 'package:chat_app/core/db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, AuthFlowType, SignOutScope, SupabaseClient;

/// The newest code in the local mail catcher for `email`.
Future<String> _latestCode(String email) async {
  final client = HttpClient();
  Future<Map<String, dynamic>> get(String path) async {
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:54324/api/v1/$path'),
    );
    final response = await request.close();
    return jsonDecode(await utf8.decodeStream(response))
        as Map<String, dynamic>;
  }

  try {
    final search = await get('search?query=to:$email');
    final newest = (search['messages'] as List).first as Map;
    final message = await get('message/${newest['ID']}');
    return RegExp(r'\b\d{6}\b').firstMatch(message['Text'] as String)![0]!;
  } finally {
    client.close();
  }
}

void main() {
  late AppDatabase database;
  late SupabaseClient client;

  setUp(() => database = AppDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  AuthRepository repository() {
    final connectivity = ConnectivityRepository(
      hasNetwork: const Stream.empty(),
    );
    client = SupabaseClient(
      'http://127.0.0.1:54321',
      Platform.environment['ANON_KEY'] ??
          (throw StateError('Use ./tool/integration_test.sh')),
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
    );
    addTearDown(client.dispose);
    addTearDown(connectivity.dispose);
    return AuthRepository(client, connectivity, database);
  }

  test('a new email is unregistered and can be sent a code twice', () async {
    final auth = repository();
    final email = 'repo-${DateTime.now().microsecondsSinceEpoch}@example.com';

    expect(await auth.isEmailRegistered(email), isFalse);
    await auth.requestCode(email);
    // Inside the server's per-email interval, so it is rate limited.
    await auth.requestCode(email);
  });

  test('a code leads to a finished account', () async {
    final auth = repository();
    final run = DateTime.now().microsecondsSinceEpoch;
    final email = 'finish-$run@example.com';
    Future<bool> finish() => auth.completeSignUp(
      password: 'correct horse',
      displayName: 'Maya',
      username: 'u${run.toRadixString(36)}',
    );

    await auth.requestCode(email);
    final code = await _latestCode(email);
    final wrong = code == '000000' ? '111111' : '000000';

    expect(await auth.verifyCode(email, wrong), isFalse);
    expect(await auth.verifyCode(email, code), isTrue);
    expect(auth.signedInEmail, email);
    expect(await auth.hasProfile(), isFalse);
    expect(await finish(), isTrue);
    // A retry: same password, and the profile is there.
    expect(await finish(), isTrue);
    expect(await auth.hasProfile(), isTrue);

    auth.signOutLocally();
    expect(auth.signedInEmail, isNull);

    expect(await auth.logIn(email, 'wrong password'), isFalse);
    expect(await auth.logIn(email, 'correct horse'), isTrue);

    final first = client;
    var expired = 0;
    final subscription = auth.sessionExpired.listen((_) => expired++);
    addTearDown(subscription.cancel);
    final elsewhere = repository();
    expect(await elsewhere.logIn(email, 'correct horse'), isTrue);
    // Revokes every session of the account, the first client's included.
    await client.auth.signOut(scope: SignOutScope.global);

    await expectLater(first.auth.refreshSession(), throwsA(anything));
    await pumpEventQueue();

    expect(expired, 1);
    expect(auth.signedInEmail, isNull);
  });

  test('logging in to an unknown account is refused', () async {
    final auth = repository();

    expect(await auth.logIn('nobody@example.com', 'whatever1'), isFalse);
  });

  test('a password reset keeps other sessions signed in', () async {
    final email = 'reset-${DateTime.now().microsecondsSinceEpoch}@example.com';
    final other = repository();
    final otherClient = client;
    await other.requestCode(email);
    expect(await other.verifyCode(email, await _latestCode(email)), isTrue);
    await other.completeSignUp(
      password: 'old-password',
      displayName: 'Maya',
      username: 'r${DateTime.now().microsecondsSinceEpoch}',
    );

    // Past the server's per-email interval.
    await Future<void>.delayed(const Duration(seconds: 2));
    final auth = repository();
    await auth.requestResetCode(email);
    expect(await auth.verifyResetCode(email, await _latestCode(email)), isTrue);
    await auth.setPassword('new-password');

    final refreshed = await otherClient.auth.refreshSession();
    expect(refreshed.session, isNotNull);

    final next = repository();
    expect(await next.logIn(email, 'old-password'), isFalse);
    expect(await next.logIn(email, 'new-password'), isTrue);
  });
}
