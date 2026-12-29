---
name: milestone
description: Implement, review and merge every open story of a GitHub milestone, then write the follow-up issue and test main on an emulator, unattended
argument-hint: "<milestone, e.g. M3>"
disable-model-invocation: true
---

# Run milestone $ARGUMENTS

You orchestrate. The user is AFK. Sub-agents write, review and test everything;
you don't read source files, diffs or whole review comments. This command is the
user's request to spawn those agents. If no milestone was given, ask.

GitHub holds all state. After a compaction or a restart, rebuild it with the
Plan step instead of relying on memory.

## Preflight
The user is still here. Check everything, report all problems at once, and start
only when it is clean. On a rerun, skip what clearly still holds.
- `gh auth status` works, no tracked file has changes, and `main` is up to date
  and green.
- `dart run tool/merge_pr.dart 0` is permitted: "no pull requests found" is a
  pass, a denied command is not.
- Docker runs, `Chat_A_API_34` is in the emulator's AVD list, 15 GB of disk are
  free, and `config/local.json` exists.
- For each open story with the `needs-user` label or a `Needs user:` line, ask
  the user to confirm that it is ready. Check only that files exist; never read
  keys.
- The labels `blocked` and `emulator-blocker` exist; create them if not.
- For each open issue of this run labeled `blocked`, tell the user what is
  missing and ask whether it is settled. If so, remove the label.
- Send a test with PushNotification and ask whether it reached the phone. If
  not: `/remote-control` in this session, and "Push when Claude decides" in
  `/config`.

## Plan
1. List the milestone's issues (`gh issue list --milestone "<full title>" --state all`).
   Add the emulator blockers that this run filed: `gh issue list --label
   emulator-blocker --state all --json number,title,state,labels,body`, only
   those with the line `Found in: <full milestone title>`.
2. Order them by ID, respecting each issue's `Blocked by` line. A blocker is
   met when its issue is closed.
3. Find where each open story stands, so that a rerun resumes. Take the verdict
   from the `Verdict:` line of the latest review by the repo owner. The first
   row that matches applies:

| State | Next step |
|---|---|
| Issue labeled `blocked` | Skip, with every story it blocks |
| No PR | Implement (reuse its branch if one exists) |
| PR with no review | Review |
| Changes requested, no newer commit | Fix |
| Commits newer than the latest review | Re-review |
| Approved at the head commit | Merge |

Show the plan in a few lines, then start.

## Loop, one story at a time
All agents share one checkout: run one at a time and wait for its report. No
stacked branches: every story starts from `main`, with its blockers merged.

1. Implement: `story-dev`, with the story ID and issue number, and anything
   earlier stories reported that affects this one.
2. Review: a fresh `pr-reviewer` whose whole prompt is `Review PR #<n>`.
   Add nothing: it must work from `REVIEW_GUIDELINES.md`, not your framing.
3. Changes requested: a fresh `story-dev` with `Fix the review findings on
   PR #<n>`, then a fresh `pr-reviewer` with `Re-review PR #<n>`. Repeat.
4. Approved: `git switch main && git pull --ff-only`, so that the script that
   runs is the one on `main`, then `dart run tool/merge_pr.dart <n>`, then pull
   again. Minor points still open go to the follow-up issue; don't fix them now.
5. Confirm that the story's issue closed.

If the script refuses, act on its reason:
- Lacks commits of `main`, or conflicts: `story-dev` merges `main` into the
  branch, then re-review.
- CI not green, or no valid verdict: re-review.
- Merge gate files: the story is blocked; the user merges it.

Never merge another way, post a verdict yourself, or change repo settings.

A story that ran out of context or failed gets one fresh agent, not a resumed
one.

## Blocked stories
A story is blocked after 3 reviews without approval, when `story-dev` reports
`WAIT FOR USER`, or when its fresh agent fails too. Re-reviews that only follow
a merge of `main` don't count, nor do reviews from before the `blocked` label
was last removed. Then:
1. Label the issue `blocked`, comment on it what is missing, and leave the PR
   open.
2. Notify the user with PushNotification: the story, the reason and what they
   can do, in one line under 200 characters.
3. Skip it and every story it blocks, and go on with the rest. Don't wait for
   an answer. If the user replies, act on it once the current agent finishes.

Only the user unblocks a story: they remove the label, or you do when their
reply settles it. The story then resumes at its row in the Plan table.

Also notify when the run has finished. Nothing else.

## Follow-up issue
When no story is left to run, spawn `milestone-summary` with the milestone, even
if stories are blocked.

## Emulator test
1. Split the merged stories into areas of at most about 4 stories. For each
   area, one after the other, spawn a fresh `emulator-tester` with the area, its
   stories and the follow-up issue number. Tell it whether another area follows.
2. Blockers: file one issue per blocker, without a milestone, labeled
   `emulator-blocker` and with the line `Found in: <full milestone title>` in
   its body, so that Plan finds it. Put it through the loop above. Then have
   one fresh `emulator-tester` retest only the failed cases. Do this once. The
   merge closed the issue, so if its case still fails, reopen it and handle it
   as under Blocked stories.
3. Spawn `milestone-summary` again to work the results into the issue.
4. Check that no emulator or Supabase container from the run is still running.

## Finish
Close the milestone if all its stories are merged. Then report: stories with PR
and state, decisions to approve, blocked stories, test results, the follow-up
issue link, and denied commands. Notify the user.
