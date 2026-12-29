# Git guidelines

Conventions for commits, branches, and merging in this repo.

## Branches

Format: `type/story-id-short-description`

- `type` is one of the commit types below.
- `story-id` is the lowercase story ID from Step 3 (e.g. `s12`).
- `short-description` is lowercase kebab-case, 2–5 words.
- Examples: `feat/s12-email-verification`, `fix/s27-offline-sync-crash`
- Work with no story (setup, tooling, docs): use `type/short-description`, e.g. `chore/flutter-scaffold`.
- `main` is the only long-lived branch. Never commit to it directly; branch first.

## Commits

Format: Conventional Commits, with the story ID in a footer.

```
type(scope): subject

Optional body: what and why, wrapped at 72 columns.

Refs: S-12
```

- **Types:** `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci`, `perf`, `style`
- **Scope** (optional): the area touched, e.g. `auth`, `friends`, `chat`, `sync`, `push`, `db`, `ui`, `edge-fn`.
- **Subject:** imperative mood, lowercase, no trailing period, 72 characters or fewer.
- **Body:** explain why, not what; the diff shows what.
- **Footer:** `Refs: S-<n>` for the story. Omit if the work has no story.
- **Breaking changes:** add `!` after the type/scope and a `BREAKING CHANGE:` footer.
- Keep commits small and focused. Each commit should leave tests passing.
- Include the agent attribution trailer when an agent authored the commit.

## Merging

- Open a PR per branch and **squash merge** into `main`.
- `main` requires the `flutter` and `database` checks.
- In a milestone run, only the orchestrator merges, and only with `dart run tool/merge_pr.dart <n>`, which checks the review verdict and CI. Never merge another way if it refuses. The user merges everything else.
- The PR title must be a valid Conventional Commit subject, since it becomes the commit on `main`.
- The squash commit subject must end with the PR number, e.g. `feat(auth): add email verification (#12)`. Merge with GitHub's default title, which appends it; if overriding with `gh pr merge --subject`, add ` (#<n>)` yourself.
- The PR description lists assumptions made for ambiguous specs (see `CLAUDE.md`).
- Delete the branch after merge.

## Safety

- No force pushes.
- Stage files by name; avoid `git add .` / `git add -A`.
- Never commit secrets (`.env`, credentials, Firebase service keys).
