# Dusk Chat

Dusk Chat is a 1:1 Android chat app, built by a pipeline of AI agents that I
designed and ran.

I set the requirements, constraints and merge rules. Claude Code agents wrote
the code, reviewed it, merged it and tested it on an emulator.
**[How the workflow works, and what went wrong](WORKFLOW.md)**

## The pipeline

```mermaid
flowchart LR
  Spec[Spec and stories<br/>me + agent] --> Dev[story-dev<br/>Sonnet]
  Dev -->|pull request| Rev[pr-reviewer<br/>Opus, fresh context]
  Rev -->|changes requested| Dev
  Rev -->|approved| Gate{merge_pr.dart}
  CI[CI] --> Gate
  Gate -->|merged| Main[main]
  Main -->|milestone done| Emu[emulator-tester]
```

- **Separate roles.** The reviewer starts fresh and never sees the author's session.
- **Merge rules in code.** [`merge_pr.dart`](tool/merge_pr.dart) merges only the
  exact commit that was approved, with green CI. It refuses PRs that change the
  gate itself.
- **State in GitHub.** An interrupted run resumes from issues, PRs and reviews.

## Results

- 41 of 43 planned stories done. A signed release and real-phone testing remain.
- In the push notifications milestone, agents built, reviewed and merged all
  7 stories unattended. Review sent 2 of the 7 PRs back, twice each.
- Emulator tests of that milestone: 78 cases passed, 3 failed (all minor),
  10 not tested or not testable.

## Worth a look

| PR | Why |
|---|---|
| [#95](https://github.com/sundarlucifer/chat-app/pull/95) | The reviewer finds a hole in the merge gate |
| [#104](https://github.com/sundarlucifer/chat-app/pull/104) | Three review rounds on notification routing |
| [#88](https://github.com/sundarlucifer/chat-app/pull/88) | Measuring where agent time goes |

## The app

Email signup with 6-digit codes, friend requests, 1:1 messaging, offline
support, read receipts and push notifications.

**Stack:** Flutter, flutter_bloc, Drift (SQLite), Supabase (Postgres, Realtime,
Edge Functions), Firebase Cloud Messaging.

**Checks on every PR:** formatting, static analysis, Dart tests with an 80%
line coverage minimum, database tests, Edge Function tests, and integration
tests against a local Supabase.

## More

[Setup](SETUP.md) · [Workflow](WORKFLOW.md) · [Product spec](PRD.md) ·
[Decisions](ALIGNMENT.md) · [Deployment](DEPLOY.md)
