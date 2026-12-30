import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Keeps what each call was given, as the real CLI would read it. Like CLI
/// 3.8.0, it refuses a write without `--yes` when stdout is not a terminal. A
/// `fail_secrets` or `fail_query` file makes that call fail.
const _fakeSupabase = r'''
#!/usr/bin/env bash
echo "$*" >> calls
for arg in "$@"; do
  case "$arg" in
    */functions.env) cp "$arg" functions.env; echo "$arg" > env_path ;;
    */vault.sql) cp "$arg" vault.sql ;;
  esac
done
if [[ " $* " != *" --yes "* ]] && ! [ -t 1 ]; then
  echo "This run can't ask because stdout is not a terminal." >&2
  exit 1
fi
if [ "$1" = secrets ] && [ -e fail_secrets ]; then exit 1; fi
if [ "$1 $2" = "db query" ] && [ -e fail_query ]; then
  cat vault.sql >&2
  exit 1
fi
''';

void main() {
  final script = File('tool/hosted_push_secrets.sh').absolute.path;
  late Directory dir;

  void write(String path, String content) => File('${dir.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  String read(String path) => File('${dir.path}/$path').readAsStringSync();

  Future<ProcessResult> run({String answer = 'yes\n'}) async {
    final process = await Process.start(
      'bash',
      [script],
      workingDirectory: dir.path,
      environment: {'PATH': '${dir.path}/bin:${Platform.environment['PATH']}'},
    );
    final stdout = process.stdout.transform(utf8.decoder).join();
    final stderr = process.stderr.transform(utf8.decoder).join();
    process.stdin.write(answer);
    await process.stdin.close();
    return ProcessResult(
      process.pid,
      await process.exitCode,
      await stdout,
      await stderr,
    );
  }

  String secretIn(String env) => RegExp(
    r'^PUSH_FUNCTION_SECRET=([0-9a-f]{64})$',
    multiLine: true,
  ).firstMatch(env)!.group(1)!;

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
    final secret = secretIn(env);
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
    expect(read('calls'), contains('secrets set --remote=abc'));
    expect(read('calls'), contains('db query --remote=abc'));
    expect(File(read('env_path').trim()).parent.existsSync(), isFalse);
  });

  test('makes a different secret on each run', () async {
    await run();
    final first = read('functions.env');
    await run();

    expect(read('functions.env'), isNot(first));
  });

  test('shows the target and the changes before asking', () async {
    final result = await run(answer: 'no\n');

    for (final shown in [
      'project abc',
      'PUSH_FUNCTION_SECRET',
      'FCM_SERVICE_ACCOUNT',
      'push_function_url',
      'push_function_secret',
    ]) {
      expect(result.stdout, contains(shown));
    }
  });

  for (final answer in ['', '\n', 'y\n', 'no\n']) {
    test('writes nothing when the answer is ${jsonEncode(answer)}', () async {
      final result = await run(answer: answer);

      expect(result.exitCode, isNot(0));
      expect(result.stdout, contains('Nothing was changed.'));
      expect(File('${dir.path}/calls').existsSync(), isFalse);
    });
  }

  test('stops before the Vault when the function secrets fail', () async {
    write('fail_secrets', '');

    final result = await run();

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('the Vault was not touched'));
    expect(read('calls'), isNot(contains('db query')));
  });

  test('reports a failed Vault write, and a rerun matches the two', () async {
    write('fail_query', '');

    final failed = await run();

    expect(failed.exitCode, isNot(0));
    expect(failed.stderr, contains('the Vault may not'));
    expect(failed.stderr, contains('Run this script again.'));
    // The fake echoed the statement: its secret must not get through.
    expect(failed.stderr, contains("'<secret>'"));
    expect(failed.stderr, isNot(contains(secretIn(read('functions.env')))));

    File('${dir.path}/fail_query').deleteSync();
    final rerun = await run();

    expect(rerun.exitCode, 0, reason: '${rerun.stderr}');
    expect(read('vault.sql'), contains("'${secretIn(read('functions.env'))}'"));
  });

  test('changes nothing when another project is linked', () async {
    write('supabase/.temp/project-ref', 'other');

    final result = await run();

    expect(result.exitCode, isNot(0));
    expect(File('${dir.path}/calls').existsSync(), isFalse);
  });
}
