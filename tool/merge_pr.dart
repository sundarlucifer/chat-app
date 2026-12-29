// Squash-merges one PR into `main`, only when its review and CI allow it.
// Usage: dart run tool/merge_pr.dart <PR number>
// Exits 0 when merged, 1 with the reason when refused.
import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, dynamic>;

const requiredChecks = ['flutter', 'database'];

/// The files that decide what gets merged. The user merges changes to them.
///
/// CI runs a PR's own version of its workflow and scripts, so green checks
/// prove nothing about a PR that changes those.
const _gateFiles = [
  '.github/',
  'tool/',
  'analysis_options.yaml',
  'REVIEW_GUIDELINES.md',
  '.claude/',
  'CLAUDE.md',
];

final _reviewTitle = RegExp(r'^\*\*(Re-review|Review) of ');
final _verdict = RegExp(
  r'^Verdict: (APPROVED|CHANGES REQUESTED) ([0-9a-f]{40})\s*$',
  multiLine: true,
);

/// Why [pr] must not be merged, or null when it may be.
///
/// [pr] is the output of `gh pr view --json`, [files] its changed files from
/// the REST API, [checkRuns] the check runs of its head commit, and [behindBy]
/// the number of `main` commits it lacks.
String? mergeRefusal({
  required Json pr,
  required List<Json> files,
  required List<Json> checkRuns,
  required int behindBy,
  required String owner,
}) {
  final head = pr['headRefOid'] as String;
  if (pr['state'] != 'OPEN') return 'the PR is not open';
  if (pr['isDraft'] == true) return 'the PR is a draft';
  if (pr['isCrossRepository'] == true) return 'the PR comes from a fork';
  if (pr['baseRefName'] != 'main') return 'the base branch is not main';

  if (files.length != pr['changedFiles']) {
    return 'the list of changed files is incomplete; the user merges this PR';
  }
  final paths = [
    for (final file in files) ...[
      file['filename'] as String,
      ?file['previous_filename'] as String?,
    ],
  ];
  for (final path in paths) {
    if (_gateFiles.any(path.startsWith)) {
      return '$path is part of the merge gate; the user merges this PR';
    }
  }

  final approval = _approvalRefusal(_list(pr['comments']), head, owner);
  if (approval != null) return approval;

  for (final name in requiredChecks) {
    final runs = checkRuns.where(
      (run) =>
          run['name'] == name &&
          (run['app'] as Json)['slug'] == 'github-actions',
    );
    if (runs.isEmpty) return 'check "$name" has not run on $head';
    if (runs.any((run) => run['conclusion'] != 'success')) {
      return 'check "$name" is not green on $head';
    }
  }
  if (behindBy > 0) return 'the branch lacks $behindBy commit(s) of main';
  return null;
}

List<Json> _list(Object? value) => (value! as List).cast<Json>();

Json _object(String source) => jsonDecode(source) as Json;

/// Only [owner]'s comments count: the repo is public, so anyone can comment.
String? _approvalRefusal(List<Json> comments, String head, String owner) {
  String? latest;
  for (final comment in comments) {
    if ((comment['author'] as Json?)?['login'] != owner) continue;
    final body = comment['body'] as String;
    if (_reviewTitle.hasMatch(body) || _verdict.hasMatch(body)) latest = body;
  }
  if (latest == null) return 'no review by $owner';
  final verdicts = _verdict.allMatches(latest).toList();
  if (verdicts.length != 1) return 'the latest review has no single verdict';
  if (verdicts.single[1] != 'APPROVED') {
    return 'the latest review requests changes';
  }
  if (verdicts.single[2] != head) {
    return 'the approval is for ${verdicts.single[2]}, but the head is $head';
  }
  return null;
}

Future<String> _gh(List<String> arguments) async {
  final result = await Process.run('gh', arguments);
  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    exit(1);
  }
  return result.stdout as String;
}

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1 || int.tryParse(arguments.single) == null) {
    stderr.writeln('Usage: dart run tool/merge_pr.dart <PR number>');
    exit(64);
  }
  final number = arguments.single;
  final repo = _object(
    await _gh(['repo', 'view', '--json', 'nameWithOwner,owner']),
  );
  final name = repo['nameWithOwner'] as String;
  const fields =
      'state,isDraft,isCrossRepository,baseRefName,headRefOid,'
      'changedFiles,comments';
  final pr = _object(
    await _gh(['pr', 'view', number, '--repo', name, '--json', fields]),
  );
  final head = pr['headRefOid'] as String;
  final (files, checks, comparison) = await (
    // Unlike `gh pr view`, this has the old path of a renamed file.
    _gh(['api', 'repos/$name/pulls/$number/files?per_page=100']),
    _gh(['api', 'repos/$name/commits/$head/check-runs?per_page=100']),
    _gh(['api', 'repos/$name/compare/main...$head']),
  ).wait;

  final refusal = mergeRefusal(
    pr: pr,
    files: _list(jsonDecode(files)),
    checkRuns: _list(_object(checks)['check_runs']),
    behindBy: _object(comparison)['behind_by'] as int,
    owner: (repo['owner'] as Json)['login'] as String,
  );
  if (refusal != null) {
    stderr.writeln('Not merged: PR #$number: $refusal');
    exit(1);
  }
  // With --repo, gh leaves the local checkout and branches alone.
  await _gh([
    'pr', 'merge', number, '--repo', name, '--squash', //
    '--delete-branch', '--match-head-commit', head,
  ]);
  stdout.writeln('Merged PR #$number at $head');
}
