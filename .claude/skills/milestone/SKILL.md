---
name: milestone
description: Implement, review and fix every open story of a GitHub milestone, unattended
argument-hint: "<milestone, e.g. M3>"
disable-model-invocation: true
---

# Run milestone $ARGUMENTS

You orchestrate. The user is AFK. Sub-agents write and review all code; you
don't read source files or diffs. This command is the user's request to spawn
those agents. If no milestone was given, ask.

## Plan
1. List the milestone's issues (`gh issue list --milestone "<full title>" --state all`).
2. Order them by ID, respecting each issue's `Blocked by` line. A blocker is
   met when it is closed or its branch is in this run's stack.
3. Find where each open story stands from GitHub, so that a rerun resumes:

| State | Next step |
|---|---|
| No PR | Implement (reuse its branch if one exists) |
| PR with no review comment | Review |
| Latest review has findings and no newer commit | Fix |
| Commits newer than the latest review | Re-review |
| Latest review says ready to merge | Done |

Merged stories are done. Show the plan in a few lines, then start.

## Loop, one story at a time
All agents share one checkout: run one at a time and wait for its report.

1. Implement: `story-dev`, with the story ID and issue number, the base branch,
   and anything left open by earlier stories that affects this one.
2. Review: a fresh `pr-reviewer` whose whole prompt is `Review PR #<n>`.
   Add nothing: it must work from `REVIEW_GUIDELINES.md`, not your framing.
3. If there are findings: a fresh `story-dev` with `Fix the review findings on
   PR #<n>`, then a fresh `pr-reviewer` with `Re-review PR #<n>`.
4. Repeat until ready to merge. After 3 reviews of one PR without that, note
   what is open on the PR and go on.

A story that ran out of context or failed gets a fresh agent, not a resumed one.

## Stacked branches
- Branch each story from the previous story's branch while that is unmerged,
  and from `main` otherwise. The PR base is the branch it was cut from.
- Check the stack before starting each story and again before the report, from
  the bottom up. A child is a PR whose branch was cut from another story's,
  whatever its base says now.
- A child must get every commit its parent gains. Without them, its squash
  merge can bring back code the parent removed, with no conflict. To check:
  `git fetch origin <child branch>`, then
  `git fetch origin pull/<parent PR>/head`, then
  `git merge-base --is-ancestor FETCH_HEAD origin/<child branch>`. Keep the
  fetches separate and in this order: `FETCH_HEAD` must be the parent, and in
  a combined fetch it is the child, so the check always passes.
- Parent squash-merged into `main`: retarget the child yourself
  (`gh pr edit <n> --base main`). If the check fails, have `story-dev` merge the
  parent PR's head (`pull/<parent PR>/head`) into the child. Merging only
  `main` does not remove that code.
- Parent still open and the check fails: have `story-dev` merge it into the
  child, at the latest before the report.
- Also have `story-dev` merge the parent (or `main`, once the parent's head is
  in the child) when GitHub reports the PR as `CONFLICTING`, or the child needs
  a change from it. Where the child also has findings to fix, use one agent for
  both. Never rebase or force push.
- A merge into a child is a new commit, so re-review it.
- After a retarget without a merge, the PR diff still shows the parent's
  changes. That is expected.

## Stops
- Never merge a PR. The user merges.
- A decision that affects the database schema or is hard to reverse: comment it
  on the issue, skip that story and what it blocks, continue with the rest.

## Report
A table of story, PR, verdict and merge state, in merge order. Then decisions
waiting on the user, anything unverified, and denied commands. Give merge
commands as `gh pr merge <n> --squash`, adding `--delete-branch` only when no
open PR is based on that branch.
