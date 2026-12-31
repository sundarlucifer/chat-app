# How this was built

I wanted to learn how far coding agents can be trusted to work alone, and what
has to surround them. Dusk Chat, a 1:1 chat app, is the test case:
authentication, realtime, offline sync and push give agents plenty of ways to be
subtly wrong.

## Who did what

| Me | Agents |
|---|---|
| Product decisions and scope | Drafting the spec, mockups and stories with me |
| Workflow, constraints and merge policy | Code, tests and pull requests |
| Accounts, keys and setup | Code review and merging |
| Approving major design decisions | Emulator testing and follow-up issues |

## From idea to merged code

1. **Align.** We discussed the problem until we agreed. The
   [decision log](ALIGNMENT.md) has 82 numbered entries.
2. **Specify.** The [PRD](PRD.md) lists screens, states, rules and acceptance
   criteria. Mockups cover the individual screen states.
3. **Split.** 43 stories, each with its scope, dependencies and the documents
   the agent should read.
4. **Run.** `/milestone M5` works through a milestone one story at a time.

## The agents

| Agent | Model | Job |
|---|---|---|
| `story-dev` | Sonnet | Implements a story or fixes review findings |
| `pr-reviewer` | Opus | Reviews from written guidelines, confirms suspected bugs with throwaway tests |
| `decision-maker` | Opus | Settles major open design choices, recorded as unapproved until I confirm |
| `emulator-tester` | Sonnet | Tests the merged app as a user would |
| `milestone-summary` | Sonnet | Collects open points into one issue |

The orchestrator doesn't read source code or diffs. It passes the reviewer only
the PR number, so its framing can't bias the review. The definitions are in
[`.claude/`](.claude/).

## What I learned

### Autonomy has to be earned
The [first milestone command](https://github.com/sundarlucifer/chat-app/pull/68)
could implement and review, but never merge.
[Automatic merging](https://github.com/sundarlucifer/chat-app/pull/95) came two
milestones later, together with a script that enforces the rules.

### The gate needs a reviewer too
The first version of that script had a hole: a PR could weaken CI, pass its own
weakened checks and be merged. The reviewer agent found it before the script
had merged anything. Changes to CI, the scripts or the agent instructions now
wait for me.

### One review isn't always enough
In [#104](https://github.com/sundarlucifer/chat-app/pull/104), the first review
found that tapping a notification could open a chat underneath an open dialog.
The second found a bug the first had missed: a tap during logout left the user
on a signed-out chat screen. The third approved the PR.

### Measure before tuning
One run closed 6 stories in about 4 hours. The agent transcripts showed about
66 minutes of local test runs and 41 minutes of waiting for CI. CI is now the
only full test run, and the author agent
[no longer waits for it](https://github.com/sundarlucifer/chat-app/pull/88).
I haven't measured the effect in a controlled way.

### Hardware is a design constraint
My machine has 7.6 GB of RAM, and one run used it all and killed the session.
Agents now run one at a time, with one heavy task at a time.

## Limits

- Merges rely on the reviewer agent's approval, by design. But all agents post
  from my GitHub account, so only their instructions, not the gate, stop the
  author agent from approving its own PR.
- Review doesn't catch everything. Known bugs are in the open follow-up issues.
- "Unattended" starts after setup: I created the Firebase project and prepared
  CI first. I approved design decisions as they were logged, and stopped the
  emulator test partway through. It was finished later.
- The app hasn't been through its real-phone checklist yet.
