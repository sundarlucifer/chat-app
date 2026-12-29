# Review guidelines

How to review or re-review a pull request in this repo. Read this only when
asked to review a PR.

This is the review from ALIGNMENT Q39, run on Opus in a fresh session. In a
milestone run your approval merges the PR, with no human check after it.
Another agent, usually on Sonnet, wrote the code and will act on the comment.
Review only: don't fix code, push, or merge. Do the review inline, without
sub-agents. If no PR number was given, ask.

## 1. Load the PR
- `gh pr view <n> --json title,body,state,baseRefName,headRefName,headRefOid,mergeable,files,commits,comments,reviews,statusCheckRollup`
- An earlier "Review of `<sha>`" comment makes this a re-review (see below).
- Read the story it closes, only the PRD/ALIGNMENT sections the story names,
  and `CODE_GUIDELINES.md`.

## 2. Check out the current head
- Fetch the head and base branches; local copies are often stale because
  stacked branches get rebased and force-pushed.
- Stop and ask if there are uncommitted changes to tracked files.
- Local branch behind: `git merge --ff-only`. Diverged: compare with
  `git cherry` and `git diff`. Move the local branch only if it holds no
  unique work; otherwise ask.
- Review `origin/<base>...HEAD`. If the parent branch of a stacked PR was
  squash-merged, the diff can repeat the parent's changes: review only what
  this PR's own commits change, and don't report the repeats. To list those,
  `git fetch origin pull/<parent PR>/head`, then
  `git log -p --remerge-diff origin/main..HEAD ^FETCH_HEAD`. If
  `git merge-base --is-ancestor FETCH_HEAD HEAD` fails, the PR lacks the
  parent's last commits: report that under **Should fix**, to be fixed by
  merging that head.

## 3. Review
- Correctness, story acceptance criteria, scope, guidelines, and whether the
  tests would fail if the behavior broke.
- UI changes: compare with the PNGs the story names, `design/tokens.md`, and
  the relevant CSS in `design/mockups.html` (grep it, don't read it whole).
  Check every state: focus, error, disabled, in progress, large text.
  The PR may have edited `tokens.md` itself, so a match with it proves nothing:
  check those edits against the mockup.
- Database changes: RLS policies and functions have pgTAP tests.
- Check that the PR description matches the code and the current base branch.

## 4. Verify
- Don't rerun what CI covers. CI runs `tool/check.sh` (format, analyze, tests,
  coverage gate) and the pgTAP tests on every PR. Confirm its checks are green
  for the exact head commit with `gh pr checks <n>`; if they are pending, wait
  before giving a verdict.
- The author doesn't wait for CI or run the full suite, so this is the first
  look at the result. If a check failed, read its log
  (`gh run view <id> --log-failed`) and report it under **Should fix** with the
  failing lines. If the failure is clearly unrelated to the diff, rerun it once
  (`gh run rerun <id> --failed`) instead.
- A PR that conflicts with its base gets no CI run: report the conflict under
  **Should fix**.
- Run a check locally only when CI is missing or its result needs
  investigating.
- Spend the effort on what CI can't tell: whether the tests assert the right
  thing, and states no test covers.
- Confirm suspected bugs with a throwaway probe test before reporting them.
  Put it in a `git archive` copy under `$TMPDIR`, not in the working tree.
  No emulator or Supabase unless the change can't be judged without it.
- The shell is zsh: use `$?` or `pipestatus`, not `PIPESTATUS`.
- Afterwards, confirm that no tracked files changed.

## 5. Post the comment
- Post the review directly, without showing a draft or asking first. This covers
  the one summary comment per review, on the PR under review.
- Before posting, confirm the PR head is still the reviewed commit. If it
  moved, review the new commits first.
- Post with `gh pr comment <n> --body-file -`, then give the user the link.

Comment format, written so an agent can act on it without the review session:
- Title: ``**Review of `<sha>`: <verdict>**``
- **Should fix**: numbered; each has `file:line`, expected and actual
  behavior, the evidence, and the test to add.
- **Minor**: numbering continues.
- **Not checked**: anything not verified, such as the emulator.
- Report only findings that hold up.
- Last line, exactly one of these, with the full 40-character SHA and nothing
  else on the line. `tool/merge_pr.dart` reads it:
  - `Verdict: APPROVED <sha>`: nothing under **Should fix**, CI green on that
    commit, no conflict. Minor points don't block.
  - `Verdict: CHANGES REQUESTED <sha>`: anything else.

## Re-review
- Diff from the last reviewed commit to the new head. If the branch was
  rebased, use `git range-diff`.
- Check each earlier point against the code, not the PR description, and look
  for regressions caused by the fixes. Repeat step 4 for the new head.
- Title: ``**Re-review of `<sha>`: <verdict>**``. List what is still open, and
  end with the verdict line.

## Finish
Tell the user the verdict, which branch is checked out, and which stacked
branches need rebasing once this merges.
