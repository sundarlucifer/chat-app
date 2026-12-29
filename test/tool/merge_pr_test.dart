import 'package:flutter_test/flutter_test.dart';

import '../../tool/merge_pr.dart';

final String head = 'a' * 40;
final String older = 'b' * 40;

Map<String, dynamic> comment(String body, {String author = 'owner'}) => {
  'author': {'login': author},
  'body': body,
};

Map<String, dynamic> review(String verdict, {String author = 'owner'}) =>
    comment('**Review of `aaaaaaa`: x**\n\nVerdict: $verdict', author: author);

Map<String, dynamic> check(String name, String? conclusion, {String? app}) => {
  'name': name,
  'conclusion': conclusion,
  'app': {'slug': app ?? 'github-actions'},
};

String? refusal({
  Map<String, dynamic> pr = const {},
  List<Map<String, dynamic>>? comments,
  List<Map<String, dynamic>>? checks,
  List<String> files = const ['lib/a.dart'],
  Map<String, dynamic>? renamed,
  int behindBy = 0,
}) => mergeRefusal(
  pr: {
    'state': 'OPEN',
    'isDraft': false,
    'isCrossRepository': false,
    'baseRefName': 'main',
    'headRefOid': head,
    'changedFiles': files.length + (renamed == null ? 0 : 1),
    'comments': comments ?? [review('APPROVED $head')],
    ...pr,
  },
  files: [
    for (final path in files) {'filename': path},
    ?renamed,
  ],
  checkRuns:
      checks ?? [check('flutter', 'success'), check('database', 'success')],
  behindBy: behindBy,
  owner: 'owner',
);

void main() {
  test('allows an approved, green, current PR', () {
    expect(refusal(), isNull);
  });

  test('refuses a PR that is closed, a draft, forked or stacked', () {
    expect(refusal(pr: {'state': 'MERGED'}), contains('not open'));
    expect(refusal(pr: {'isDraft': true}), contains('draft'));
    expect(refusal(pr: {'isCrossRepository': true}), contains('fork'));
    expect(refusal(pr: {'baseRefName': 'feat/s1-x'}), contains('not main'));
  });

  test('ignores approvals by anyone but the owner', () {
    expect(
      refusal(comments: [review('APPROVED $head', author: 'stranger')]),
      contains('no review'),
    );
  });

  test('refuses an approval of an older commit', () {
    expect(
      refusal(comments: [review('APPROVED $older')]),
      contains('but the head is'),
    );
  });

  test('goes by the latest review', () {
    final approved = review('APPROVED $head');
    final changes = review('CHANGES REQUESTED $head');
    expect(refusal(comments: [approved, changes]), contains('changes'));
    expect(refusal(comments: [changes, approved]), isNull);
    expect(
      refusal(comments: [approved, comment('Findings addressed.')]),
      isNull,
    );
  });

  test('refuses a review without exactly one verdict line', () {
    final approved = review('APPROVED $head');
    expect(
      refusal(comments: [approved, comment('**Re-review of `a`: ready**')]),
      contains('no single verdict'),
    );
    expect(
      refusal(comments: [review('APPROVED $head\nVerdict: APPROVED $head')]),
      contains('no single verdict'),
    );
    expect(
      refusal(comments: [review('APPROVED $head, once CI is green')]),
      contains('no single verdict'),
    );
  });

  test('refuses missing, pending, failed and look-alike checks', () {
    final flutter = check('flutter', 'success');
    expect(refusal(checks: [flutter]), contains('has not run'));
    for (final conclusion in [null, 'failure', 'skipped']) {
      expect(
        refusal(checks: [flutter, check('database', conclusion)]),
        contains('not green'),
      );
    }
    expect(
      refusal(
        checks: [
          flutter,
          check('database', 'success', app: 'other'),
        ],
      ),
      contains('has not run'),
    );
  });

  test('refuses a branch that lacks commits of main', () {
    expect(refusal(behindBy: 2), contains('lacks 2'));
  });

  test('leaves changes to the gate itself to the user', () {
    for (final path in [
      'tool/merge_pr.dart',
      'REVIEW_GUIDELINES.md',
      '.claude/agents/pr-reviewer.md',
      'CLAUDE.md',
      '.github/workflows/ci.yml',
      'tool/check.sh',
      'tool/coverage_gate.dart',
      'tool/integration_test.sh',
      'analysis_options.yaml',
    ]) {
      expect(refusal(files: ['lib/a.dart', path]), contains('merge gate'));
    }
    expect(refusal(pr: {'changedFiles': 101}), contains('incomplete'));
  });

  test('checks both paths of a renamed file', () {
    Map<String, dynamic> rename(String from, String to) => {
      'filename': to,
      'previous_filename': from,
    };
    expect(
      refusal(renamed: rename('REVIEW_GUIDELINES.md', 'docs/review.md')),
      contains('REVIEW_GUIDELINES.md is part of the merge gate'),
    );
    expect(
      refusal(renamed: rename('lib/a.sh', 'tool/a.sh')),
      contains('tool/a.sh is part of the merge gate'),
    );
    expect(refusal(renamed: rename('lib/b.dart', 'lib/c.dart')), isNull);
  });
}
