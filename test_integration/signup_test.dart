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

Future<String> _prepare(String email, String username) async {
  final reply = await _post('/rest/v1/rpc/prepare_signup', {
    'p_email': email,
    'p_username': username,
  });
  expect(reply.status, 200);
  return reply.body! as String;
}

Future<Reply> _signUp(String email, String password, String username) =>
    _post('/auth/v1/signup', {
      'email': email,
      'password': password,
      'data': {'username': username, 'display_name': 'Name of $username'},
    });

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

Future<Reply> _verify(String email, String code) =>
    _post('/auth/v1/verify', {'type': 'signup', 'email': email, 'token': code});

Future<Object?> _ownProfiles(Reply session) async {
  final reply = await _send(
    'GET',
    '$_api/rest/v1/profiles?select=username,display_name',
    key: _key('ANON_KEY'),
    token: (session.body! as Map)['access_token'] as String,
  );
  return reply.body;
}

void main() {
  // Unique per run: the stack keeps its data between runs.
  final run = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  String email(String name) => '$name-$run@example.test';
  String username(String name) => '${name}_$run';

  test('a repeated unverified signup replaces the account', () async {
    final address = email('repeat');
    expect(await _prepare(address, username('old')), 'ready');
    expect(
      (await _signUp(address, 'password-old', username('old'))).status,
      200,
    );
    await Future<void>.delayed(_emailInterval);

    expect(await _prepare(address, username('new')), 'ready');
    expect(
      (await _signUp(address, 'password-new', username('new'))).status,
      200,
    );

    expect(await _accounts(address), hasLength(1));
    final codes = await _codes(address);
    expect(codes, hasLength(2), reason: 'each signup sends a code');
    expect((await _verify(address, codes.first)).status, 200);

    expect((await _logIn(address, 'password-old')).status, 400);
    final session = await _logIn(address, 'password-new');
    expect(session.status, 200);
    expect(await _ownProfiles(session), [
      {
        'username': username('new'),
        'display_name': 'Name of ${username('new')}',
      },
    ]);
    // The replaced username is free again.
    expect(await _prepare(email('other'), username('old')), 'ready');
  });

  test('a verified email is already registered and unchanged', () async {
    final address = email('done');
    await _signUp(address, 'password-old', username('done'));
    final code = (await _codes(address)).single;
    expect((await _verify(address, code)).status, 200);
    final before = await _accounts(address);
    await Future<void>.delayed(_emailInterval);

    expect(await _prepare(address, username('again')), 'already_registered');
    final direct = await _signUp(address, 'password-new', username('again'));
    expect(direct.status, 422);
    expect((direct.body! as Map)['error_code'], 'user_already_exists');

    final after = await _accounts(address);
    expect(after.single['id'], before.single['id']);
    expect(after.single['updated_at'], before.single['updated_at']);
    expect(await _codes(address), hasLength(1));
    expect((await _logIn(address, 'password-new')).status, 400);
    final session = await _logIn(address, 'password-old');
    expect(await _ownProfiles(session), [
      {
        'username': username('done'),
        'display_name': 'Name of ${username('done')}',
      },
    ]);
  });

  test('a taken username creates no account', () async {
    await _signUp(email('first'), 'password-one', username('held'));

    expect(await _prepare(email('second'), username('held')), 'username_taken');
    // Losing a race for the name: GoTrue only reports a generic failure.
    final direct = await _signUp(
      email('second'),
      'password-two',
      username('held'),
    );
    expect(direct.status, 500);
    expect(await _accounts(email('second')), isEmpty);
  });
}
