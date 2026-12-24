## S-7: Server side of signup and profiles
Labels: area:auth
Blocked by: S-3
Read: PRD 3.1 (flows), 4.3; Q9, Q10, Q44

Scope:
- `profiles` table: username (unique, `^[a-z0-9_]{3,20}$`), display name (1-30, trimmed), created with the auth user.
- Username reserved from signup; an unverified account is invisible to others.
- Signup again with the same unverified email replaces the old profile, password and username, and sends a new code.
- Callers can tell apart "already registered" (verified email) and "username taken".
- RLS: a user reads and updates only their own profile (display name only).

Out of scope: screens (S-8), search (S-14).

Notes: check how the local GoTrue actually handles a repeated signup (verified and unverified) before designing; don't assume it updates metadata or password. State the mechanism in the PR.

Acceptance:
- [ ] Invalid or taken usernames and invalid display names are rejected by the database (pgTAP).
- [ ] A client can't read or update another user's profile, or change its own username (pgTAP).
- [ ] A repeated unverified signup leaves one account with the new username and password (integration test).
- [ ] Signup with a verified email returns a distinct "already registered" result and changes nothing.

Covers: AU1, AU3, AU8, AU9

## S-8: Sign up screen
Labels: area:auth
Blocked by: S-5, S-6, S-7
Read: PRD 3.1; Q9, Q44; PNGs `signup_*`

Scope:
- Form: email, password, display name, @username (auto-lowercased), with inline validation.
- States: default, field errors, submitting, offline, server error, email already registered (route to Login), username taken.
- Success goes to Verify email (placeholder until S-9) and the router gains an auth section.

Out of scope: code entry (S-9), Login (S-10).

Acceptance:
- [ ] Out-of-rule usernames, passwords under 8 and empty or over-30 display names show inline errors with no network call.
- [ ] Uppercase username input is lowercased.
- [ ] "Username taken" and "already registered" each show their own state; the latter routes to Login.
- [ ] Offline and server error states match the PNGs and keep the typed values.

Covers: AU1, AU2, AU3, AU4, OF5

## S-9: Verify email screen
Labels: area:auth
Blocked by: S-8
Read: PRD 3.1; Q5, Q45, Q46; PNGs `verify-email_*`

Scope:
- 6-digit code entry and verification; success enters the app (placeholder home until S-10).
- Resend with a 60 s client-side countdown, no maximum.
- States: default, submitting, wrong code, expired code, resend sent, cooldown, offline, server error.

Out of scope: unverified login entry (S-10).

Notes: confirm how the server distinguishes wrong from expired codes; if it returns one error for both, raise it in the PR with the approach taken.

Acceptance:
- [ ] A valid code verifies the account and enters the app.
- [ ] A wrong code and an expired code show distinct errors.
- [ ] Resend requests a new code and disables the button for 60 s with a visible countdown (bloc test with fake time).
- [ ] Offline shows the offline state without crashing.

Covers: AU4, AU5, AU7, OF5

## S-10: Splash, Login and session routing
Labels: area:auth
Blocked by: S-9
Read: PRD 3.1, 4.6; Q8, Q21, Q47; PNGs `splash_checking`, `login_*`, `verify-email_unverified`

Scope:
- Splash: a stored session opens Chats without a network check, else Login.
- Login states: default, submitting, invalid credentials, unverified email, offline, server error.
- Unverified login goes to Verify email and sends a fresh code (respecting the cooldown).
- A rejected session refresh goes to Login without wiping local data.
- Home shell with Chats and Friends tabs (empty placeholders) and a Settings icon.

Out of scope: reset flow (S-11), tab content.

Acceptance:
- [ ] A stored session opens Chats offline; no session opens Login.
- [ ] Wrong credentials show an error.
- [ ] Unverified login opens the code screen and sends one code.
- [ ] A rejected refresh routes to Login and leaves the database untouched.

Covers: AU10, AU11, AU17, MS21, OF5

## S-11: Forgot password
Labels: area:auth
Blocked by: S-10
Read: PRD 3.1; Q7, Q45, Q46; PNGs `forgot-password_*`, `reset-password_*`

Scope:
- Email screen, then code plus new password screen (min 8), ending signed in.
- Same expiry and 60 s resend cooldown as verification; other sessions stay signed in.
- All states in the PNGs.

Out of scope: change password while logged in (not in v1).

Acceptance:
- [ ] Email, code and new password works and ends on Chats; the new password works at next login.
- [ ] A wrong or expired code and a weak password show their errors.
- [ ] Resend has the 60 s countdown.
- [ ] Another session of the same user stays signed in (integration test).
- [ ] Offline shows the offline state on both screens.

Covers: AU12, OF5

## S-12: Settings and display name
Labels: area:auth
Blocked by: S-10
Read: PRD 3.1; Q9, Q48; PNGs `settings_default`, `settings_editing`, `settings_saving`, `settings_validation-error`, `settings_save-error`, `settings_offline`

Scope:
- Settings shows editable display name, read-only @username and email, app version.
- Edit and save with inline validation; saving needs a connection.
- Profile data is cached in Drift and rendered from it.

Out of scope: log out (S-13), "Notifications are off" row (S-40).

Acceptance:
- [ ] A valid display name saves and persists; 1-30 trimmed is validated inline.
- [ ] Offline, cached values show and save is disabled.
- [ ] A save failure shows an error and keeps the typed value.
- [ ] Username and email can't be edited.

Covers: AU15, AU16, OF5

## S-13: Log out
Labels: area:auth
Blocked by: S-12
Read: PRD 3.1, 4.6; Q29; PNGs `settings_logging-out`, `settings_logout-failed`, `settings_logout-offline`

Scope:
- Log out online: sign out, `wipe()`, show Login.
- Offline or failed: offer "Log out anyway", which wipes and signs out locally.
- One logout sequence with a hook for steps before sign-out (push token removal plugs in at S-35).

Out of scope: push token (S-35), unsent-message confirmation (S-25).

Acceptance:
- [ ] Online log out wipes the local database and shows Login.
- [ ] A failed or offline log out offers "Log out anyway".
- [ ] "Log out anyway" works with no network and wipes data.
- [ ] Logging in as another user afterwards shows none of the previous data.

Covers: AU13, AU14, OF5, OF12
