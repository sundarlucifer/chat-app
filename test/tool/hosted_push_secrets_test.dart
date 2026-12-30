import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps what each call was given, as the real CLI would read it.
const _fakeSupabase = r'''
#!/usr/bin/env bash
echo "$*" >> calls
for arg in "$@"; do
  case "$arg" in
    */functions.env) cp "$arg" functions.env; echo "$arg" > env_path ;;
    */vault.sql) cp "$arg" vault.sql ;;
  esac
done
''';

void main() {
  final script = File('tool/hosted_push_secrets.sh').absolute.path;
  late Directory dir;

  void write(String path, String content) => File('${dir.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  String read(String path) => File('${dir.path}/$path').readAsStringSync();

  Future<ProcessResult> run() => Process.run(
    'bash',
    [script],
    workingDirectory: dir.path,
    environment: {'PATH': '${dir.path}/bin:${Platform.environment['PATH']}'},
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('hosted_push_secrets');
    write('config/hosted.json', '{"SUPABASE_URL": "https://abc.supabase.co"}');
    write(
      'config/fcm-service-account.json',
      '{\n  "private_key": "line1\\nline2"\n}\n',
    );
    write('supabase/.temp/project-ref', 'abc');
    write('bin/supabase', _fakeSupabase);
    Process.runSync('chmod', ['+x', '${dir.path}/bin/supabase']);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('gives the function and the Vault the same new secret', () async {
    final result = await run();
    expect(result.exitCode, 0, reason: '${result.stderr}');

    final env = read('functions.env');
    final secret = RegExp(
      r'^PUSH_FUNCTION_SECRET=([0-9a-f]{64})$',
      multiLine: true,
    ).firstMatch(env)!.group(1)!;
    final sql = read('vault.sql');
    expect(sql, contains("'$secret'"));
    expect(sql, contains("'https://abc.supabase.co/functions/v1/push'"));
    expect(sql, contains("'push_function_url'"));
    expect(sql, contains("'push_function_secret'"));

    final key = RegExp(
      r"^FCM_SERVICE_ACCOUNT='(.*)'$",
      multiLine: true,
    ).firstMatch(env)!.group(1)!;
    expect(jsonDecode(key), {'private_key': 'line1\nline2'});

    expect('${result.stdout}${result.stderr}', isNot(contains(secret)));
    expect(read('calls'), isNot(contains(secret)));
    expect(read('calls'), contains('db query --remote'));
    expect(File(read('env_path').trim()).parent.existsSync(), isFalse);
  });

  test('makes a different secret on each run', () async {
    await run();
    final first = read('functions.env');
    await run();

    expect(read('functions.env'), isNot(first));
  });

  test('changes nothing when another project is linked', () async {
    write('supabase/.temp/project-ref', 'other');

    final result = await run();

    expect(result.exitCode, isNot(0));
    expect(File('${dir.path}/calls').existsSync(), isFalse);
  });
}
