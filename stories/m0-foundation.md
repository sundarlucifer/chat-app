## S-1: Flutter scaffold
Labels: area:infra
Blocked by: none
Read: PRD 4.1, 4.2, 4.3; Q36, Q72; GIT_GUIDELINES.md

Scope:
- Flutter Android project: minSdk 29, portrait only, `allowBackup=false`.
- Feature-first folders (`auth`, `friends`, `chat`, `push`), each with `data`, `bloc`, `ui`; flutter_bloc.
- `--dart-define-from-file` config for Supabase URL and anon key, with a committed example file and local values pointing at `10.0.2.2`.
- `.gitignore` for hosted config, signing keys, `google-services.json`, service account keys.

Out of scope: CI (S-2), Supabase project (S-3), theme (S-4), Firebase (S-34).

Acceptance:
- [ ] The app builds and launches on an API 34 emulator.
- [ ] The config file passed at build time selects local or hosted, proven by a test of the config reader.
- [ ] The merged manifest has `allowBackup="false"`, minSdk 29 and portrait orientation.
- [ ] No secrets or hosted config are tracked by git.

Covers: XC1, XC7

## S-2: CI with coverage gate
Labels: area:infra
Blocked by: S-1
Read: PRD 4.8; Q38, Q39

Scope:
- GitHub Actions on PRs and `main`: format check, `flutter analyze`, `flutter test --coverage`.
- Gate at 80% line coverage on hand-written Dart, excluding generated files. Untested hand-written files count as uncovered.
- A script that runs the same gate locally with quiet output.

Out of scope: database and Edge Function jobs (S-3, S-36).

Acceptance:
- [ ] CI runs on every PR and fails on an analyze error or failing test.
- [ ] CI fails below 80% coverage, verified once with a deliberately uncovered file.
- [ ] Generated files are excluded; a hand-written file that no test imports still counts.

Covers: XC8

## S-3: Local Supabase and pgTAP
Labels: area:infra, needs-user
Blocked by: S-2
Read: PRD 4.1, 4.3; Q2, Q5, Q38, Q46
Needs user: Docker and Supabase CLI installed.

Scope:
- `supabase init`; `config.toml` with email confirmation on, 6-digit codes, `auth.email.otp_expiry = 3600`, minimum password length 8.
- Email templates that send the code, not a link, for signup and recovery.
- pgTAP harness, including a test that every `public` table has RLS enabled.
- CI job that starts Supabase, applies migrations and runs the database tests.
- README section: start the stack, read codes from the local mail catcher.

Out of scope: tables and functions (S-7 onward), hosted project (S-41).

Acceptance:
- [ ] `supabase start` and `supabase test db` pass locally and in CI.
- [ ] A test fails if `otp_expiry` in `config.toml` is not 3600.
- [ ] The RLS guard test fails for a `public` table without RLS.

Covers: AU6 (local), XC3 (guard)

## S-4: Theme and shared widgets
Labels: area:infra
Blocked by: S-1
Read: PRD 4.4; Q32-Q35; design/tokens.md; PNGs `signup_default`, `friends_populated`

Scope:
- `ThemeData` from `tokens.md` (colors, type, spacing), bundled fonts.
- Dark only, ignoring the system setting.
- Shared widgets: primary and secondary button (with in-progress spinner), text field with inline error, initials avatar.

Out of scope: state views (S-5), any screen.

Acceptance:
- [ ] With the system set to light, the app still renders the dark theme (widget test).
- [ ] Colors, fonts and spacing come from the theme and match `tokens.md`.
- [ ] Widget tests cover button progress, field error and avatar initials.

Covers: XC4, AU18

## S-5: Shared states and error handling
Labels: area:infra
Blocked by: S-4
Read: PRD 4.3, 4.5; Q59, Q68; PNGs `chats_loading`, `chats_empty`, `chats_error`

Scope:
- Loading, empty and error views; the error view has "Try again".
- One mapper from exceptions to `network` (treated as offline) or `unexpected` ("Something went wrong. Try again.").
- A logger that is the only logging path and never receives message text, passwords or codes.

Out of scope: offline banner (S-20).

Acceptance:
- [ ] Network errors map to offline; any other error maps to the generic message.
- [ ] No raw exception text or status code reaches the UI (tested on the mapper).
- [ ] The error view calls its retry callback.
- [ ] A lint or test fails on direct `print` or `debugPrint` outside the logger.

Covers: XC5, XC6

## S-6: Drift database and connectivity state
Labels: area:infra
Blocked by: S-1
Read: PRD 3.4 (flows), 4.2; Q36, Q59

Scope:
- Drift database setup with migration strategy and a `wipe()` that clears every table. Feature tables arrive with their stories.
- Connectivity state: offline when the OS reports no network or a request or Realtime connection reports a network error; any successful request clears it. Exposed as a bloc.

Out of scope: banner and catch-up (S-20).

Acceptance:
- [ ] A network error sets offline even when the OS reports a network.
- [ ] A successful request clears offline; an OS "connected" event alone does not.
- [ ] `wipe()` empties all registered tables, tested so a new table can't be missed.

Covers: OF6
