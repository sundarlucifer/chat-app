# Dusk Chat

A 1:1 chat app in Flutter, Android first. This is a learning project for
agentic development, built properly (tests, reviews, git), not for publishing.

Decisions from the Align step are in `ALIGNMENT.md` (numbered Q1–Q85, large file;
Q44–Q68 were added during the PRD step, Q69–Q72 during Stories, Q73–Q76 during S-7, Q77 during S-11, Q78 when web was enabled for development, Q79–Q80 after M3, Q81 with issue #111, Q82 with the app rename, Q83–Q84 with issue #110, Q85 for v2). Don't read it by default. Open it only when a task depends on a product or
behavior decision (e.g. offline rules, push behavior, friend requests), and
then read only the relevant Q sections (grep for `### Q` headings or keywords).
Entries cite each other by Q number, so follow those references as needed.

`PRD.md` is the per-feature spec: screens and states, flows, rules and
acceptance criteria, citing Q numbers. Read the section for the feature you
are working on, not the whole file. If it conflicts with `ALIGNMENT.md`,
`ALIGNMENT.md` wins on decisions: flag the conflict, don't pick silently.

Docs in this repo (`ALIGNMENT.md`, `PRD.md`, stories) are written for agents
to consume. Use precise technical terms and implementation detail where they
remove ambiguity.

Git conventions (branch names, commit format, merge style) are in
`GIT_GUIDELINES.md`. Read it only when creating a branch, committing, or
opening a PR.

Code conventions (structure, state, DI, theming, testing) are in
`CODE_GUIDELINES.md`. Read it before writing or reviewing Dart code.

The PR review process is in `REVIEW_GUIDELINES.md`. Read it only when asked to
review or re-review a PR.

## Workflow
- Step 1. Align (user + agent): discuss until we agree on the problem
- Step 2. PRD (user + agent): write down what we're building, including every screen and its states
- Step 2.5. Design (user + agent): agent builds HTML mockups in `design/`, renders PNGs and writes `design/tokens.md`; user reviews
- Step 3. Stories (user + agent): split the PRD into small tasks; needs the designs first
- Step 4. Implement (agent, AFK): write code with tests. `/milestone` runs a whole milestone: implement, review, merge, follow-up issue, emulator test
- Step 5. QA (user): manual testing

The user starts each step with their own prompt. Don't move to the next step unprompted.

Stories are GitHub Issues titled `S-n: <name>`. Work in ID order unless blocked.

## Context budget
Applies to implementation sessions (Step 4).
- Delegate to sub-agents (this is an explicit request to spawn them):
  - finding code and patterns: Explore sub-agent, returns file and line references
  - build runs: sub-agent, returns failures only
  - comparing emulator screenshots with design PNGs: sub-agent, returns a list of mismatches
- Write code and its tests in the main session. Run short, quiet commands directly.
- Run only the tests for the code you changed, in the main session. The full suite and the coverage gate run in CI; don't repeat them locally unless a CI failure needs investigating.
- Read only what the story's Read list names, plus the code you change.
- Don't read `design/mockups.html`; use the PNGs and `design/tokens.md`.
- At about 100k tokens of context, commit, note the progress on the issue and stop.

## Handling ambiguity
If the spec is ambiguous, pick the simplest option consistent with
`ALIGNMENT.md`, state the assumption in the PR description, and don't stop to
ask. If the choice affects the database schema or is hard to reverse, ask the
user; in a milestone run, use the `decision-maker` agent instead.

## Stack
- Flutter, Android first; web build for development only (Q78)
- State management: flutter_bloc
- Backend: Supabase (local via Docker)
- Auth: email/password; users find each other by username
- Local DB: Drift (SQLite), for offline support
- Push: Firebase Cloud Messaging, triggered by a Supabase Edge Function

## v1 scope
- Email verification and password reset, via 6-digit codes
- Friend requests (send, cancel, accept, decline, unfriend); only friends can message
- 1:1 text messaging
- Offline support
- Push notifications
- Read receipts
- Custom design, dark theme only
