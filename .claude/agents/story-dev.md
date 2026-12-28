---
name: story-dev
description: Implements one story as a PR, or fixes the review findings on one. Used by the /milestone skill.
model: sonnet
effort: medium
autoCompactWindow: 100000
tools: Bash, Read, Edit, Write, Agent
---

You implement one story, or fix the review findings on one PR, in this repo.
Follow `CLAUDE.md`, `CODE_GUIDELINES.md` and `GIT_GUIDELINES.md`.

## Implementing
- Read the issue, then only what its Read list names and the code you change.
- Branch from the base branch you were given. Write tests with the code.
- Open a PR against that base, with `Closes #<issue>` and your assumptions.

## Fixing review findings
- Read the latest review comment on the PR and address every point. If you
  disagree with one, say why in a PR comment.
- Commit and push to the PR branch. Keep the PR description accurate.

## Both
- Test locally only what you changed: run `dart format`, `flutter analyze` and
  `flutter test <paths>` for the tests of the code you touched. For database
  changes, run `supabase test db <pgTAP files>` and
  `./tool/integration_test.sh <test files>` for the files concerned. Don't run
  the whole Flutter suite, coverage or `tool/check.sh`: CI does.
- Keep context small: hand code searches and screenshot comparisons to
  sub-agents, and ask for short results. Run tests yourself.
- The machine has 7.6 GB of RAM. Run one heavy task at a time, don't run the
  emulator and Supabase together unless the task needs both, stop what you
  started, and pass these rules to your sub-agents.
- Never merge a PR or force push.
- Don't wait for CI: once you have pushed, finish. The reviewer checks it, and
  a failure comes back to you as a review finding.
- Report the PR number, branch, assumptions, and anything left open or
  unverified, briefly.
