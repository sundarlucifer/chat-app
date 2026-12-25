// Signup against the local Supabase stack, over its HTTP API. Not part of
// `flutter test`; run it with `./tool/integration_test.sh`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _api = 'http://127.0.0.1:54321';
const _mail = 'http://127.0.0.1:54324';

/// GoTrue rejects a second email to one user within `SMTP_MAX_FREQUENCY`,
/// which is 1 s locally. The server has its own clock, so this waits for real.
const _emailInterval = Duration(milliseconds: 1100);

typedef Reply = ({int status, Object? body});

String _key(String name) =>
    Platform.environment[name] ??
    (throw StateError('$name is not set; use ./tool/integration_test.sh'));

Future<Reply> _send(
  String method,
  String url, {
  Object? body,
  String? key,
  String? token,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse(url));
    if (key != null) {
      request.headers
        ..set('apikey', key)
        ..set('authorization', 'Bearer ${token ?? key}');
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return (
      status: response.statusCode,
      body: text.isEmpty ? null : jsonDecode(text),
    );
  } finally {
    client.close();
  }
}

Future<Reply> _post(String path, Object body) =>
    _send('POST', '$_api$path', body: body, key: _key('ANON_KEY'));

Future<bool> _isRegistered(String email) async {
  final reply = await _post('/rest/v1/rpc/is_email_registered', {
    'p_email': email,
  });
  expect(reply.status, 200);
  return reply.body! as bool;
}

/// What the app's email step and "Resend" call (`signInWithOtp`).
Future<Reply> _requestCode(String email) =>
    _post('/auth/v1/otp', {'email': email, 'create_user': true});

/// A password signup made outside the app, on anyone's address.
Future<Reply> _passwordSignUp(String email, String password) =>
    _post('/auth/v1/signup', {'email': email, 'password': password});

Future<Reply> _logIn(String email, String password) => _post(
  '/auth/v1/token?grant_type=password',
  {'email': email, 'password': password},
);

/// The codes emailed to `email`, newest first.
Future<List<String>> _codes(String email) async {
  final search = await _send('GET', '$_mail/api/v1/search?query=to:$email');
  final messages = (search.body! as Map)['messages'] as List;
  return [
    for (final message in messages)
      RegExp(r'\b\d{6}\b').firstMatch(
        ((await _send(
                  'GET',
                  '$_mail/api/v1/message/${(message as Map)['ID']}',
                )).body!
                as Map)['Text']
            as String,
      )![0]!,
  ];
}

Future<List<Map<String, dynamic>>> _accounts(String email) async {
  final reply = await _send(
    'GET',
    '$_api/auth/v1/admin/users?per_page=1000',
    key: _key('SERVICE_ROLE_KEY'),
  );
  return ((reply.body! as Map)['users'] as List)
      .cast<Map<String, dynamic>>()
      .where((user) => user['email'] == email)
      .toList();
}

Future<Reply> _verify(String email, String code, {String type = 'email'}) =>
    _post('/auth/v1/verify', {'type': type, 'email': email, 'token': code});

String _token(Reply session) =>
    (session.body! as Map)['access_token'] as String;

Future<Reply> _setPassword(Reply session, String password) => _send(
  'PUT',
  '$_api/auth/v1/user',
  body: {'password': password},
  key: _key('ANON_KEY'),
  token: _token(session),
);

Future<Reply> _completeProfile(Reply session, String username) => _send(
  'POST',
  '$_api/rest/v1/rpc/complete_profile',
  body: {'p_username': username, 'p_display_name': 'Name of $username'},
  key: _key('ANON_KEY'),
  token: _token(session),
);

Future<Object?> _ownProfiles(Reply session) async {
  final reply = await _send(
    'GET',
    '$_api/rest/v1/profiles?select=username',
    key: _key('ANON_KEY'),
    token: _token(session),
  );
  return reply.body;
}

/// Requests a code and enters it.
Future<Reply> _verifyEmail(String email) async {
  expect((await _requestCode(email)).status, 200);
  final session = await _verify(email, (await _codes(email)).first);
  expect(session.status, 200);
  return session;
}

void main() {
  // Unique per run: the stack keeps its data between runs.
  final run = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  String email(String name) => '$name-$run@example.test';
  String username(String name) => '${name}_$run';

  Future<void> pause() => Future<void>.delayed(_emailInterval);

  test('a new email is verified, then set up', () async {
    final address = email('new');
    expect(await _isRegistered(address), isFalse);
    final session = await _verifyEmail(address);
    expect(await _ownProfiles(session), isEmpty);

    expect((await _setPassword(session, 'password-own')).status, 200);
    expect((await _completeProfile(session, username('new'))).body, 'created');

    expect(await _isRegistered(address), isTrue);
    final login = await _logIn(address, 'password-own');
    expect(await _ownProfiles(login), [
      {'username': username('new')},
    ]);
  });

  test('an unverified repeat keeps one account with a new code', () async {
    final address = email('repeat');
    await _requestCode(address);
    final first = (await _codes(address)).single;
    await pause();
    await _requestCode(address);

    expect(await _accounts(address), hasLength(1));
    final codes = await _codes(address);
    expect(codes, hasLength(2));
    expect((await _verify(address, first)).status, 403);
    expect((await _verify(address, codes.first)).status, 200);
  });

  test('a verified, unfinished signup resumes and can finish', () async {
    final address = email('resume');
    final earlier = await _verifyEmail(address);
    expect((await _setPassword(earlier, 'password-own')).status, 200);
    await pause();

    expect(await _isRegistered(address), isFalse);
    // A verified address gets the magic link template, which must send a code.
    final session = await _verifyEmail(address);
    expect(await _ownProfiles(session), isEmpty);
    final again = await _setPassword(session, 'password-own');
    expect((again.body! as Map)['error_code'], 'same_password');
    expect(
      (await _completeProfile(session, username('resume'))).body,
      'created',
    );
  });

  test('a profile needs a password', () async {
    final session = await _verifyEmail(email('nopass'));
    expect((await _completeProfile(session, username('nopass'))).status, 403);
  });

  test('a taken username leaves the account unfinished', () async {
    final first = await _verifyEmail(email('first'));
    await _setPassword(first, 'password-own');
    await _completeProfile(first, username('held'));
    final second = await _verifyEmail(email('second'));
    await _setPassword(second, 'password-own');

    expect(
      (await _completeProfile(second, username('held'))).body,
      'username_taken',
    );
    expect(await _ownProfiles(second), isEmpty);
    expect((await _completeProfile(second, username('free'))).body, 'created');
  });

  test('a password planted before the app signup does not work', () async {
    final address = email('planted');
    expect((await _passwordSignUp(address, 'password-evil')).status, 200);
    await pause();

    await _verifyEmail(address);

    expect((await _logIn(address, 'password-evil')).status, 400);
  });

  test('a password planted during the app signup does not work', () async {
    final address = email('late');
    await _requestCode(address);
    await pause();
    await _passwordSignUp(address, 'password-evil');

    expect((await _verify(address, (await _codes(address)).first)).status, 200);

    expect((await _logIn(address, 'password-evil')).status, 400);
  });

  test('verifying a planted signup code discards its password', () async {
    final address = email('direct');
    await _passwordSignUp(address, 'password-evil');
    // No code request from the app first, which would drop the password too.
    final code = (await _codes(address)).single;
    expect((await _verify(address, code)).status, 200);

    expect((await _logIn(address, 'password-evil')).status, 400);
  });

  test('a planted password does not survive a password reset', () async {
    final address = email('reset');
    await _passwordSignUp(address, 'password-evil');
    await pause();
    // "Forgot password" verifies the address before a new one is chosen.
    await _post('/auth/v1/recover', {'email': address});
    final code = (await _codes(address)).first;
    expect((await _verify(address, code, type: 'recovery')).status, 200);

    expect((await _logIn(address, 'password-evil')).status, 400);
  });

  test('a password signup on a finished account changes nothing', () async {
    final address = email('done');
    final session = await _verifyEmail(address);
    await _setPassword(session, 'password-own');
    await _completeProfile(session, username('done'));
    final before = await _accounts(address);
    await pause();

    final direct = await _passwordSignUp(address, 'password-evil');
    expect(direct.status, 422);
    expect((direct.body! as Map)['error_code'], 'user_already_exists');

    final after = await _accounts(address);
    expect(after.single['updated_at'], before.single['updated_at']);
    expect((await _logIn(address, 'password-evil')).status, 400);
    expect((await _logIn(address, 'password-own')).status, 200);
  });
}
