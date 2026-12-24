## S-34: Firebase setup
Labels: area:push, needs-user
Blocked by: S-1
Read: PRD 3.5 (constraints), 4.1, 4.3; Q62
Needs user: Firebase project, `google-services.json`, service account key.

Scope:
- Add FCM to the Android app; config kept out of git, with documented placement.
- CI still builds and tests without the real config.
- Emulator note: Google Play system image required.

Acceptance:
- [ ] The app obtains an FCM token on an emulator.
- [ ] CI passes without any Firebase secret.
- [ ] No Firebase config or key is tracked by git.

Covers: XC1

## S-35: Push token registration
Labels: area:push
Blocked by: S-13, S-34
Read: PRD 3.5; Q8, Q29, Q64

Scope:
- Token table, one row per user; registering removes other users' rows with that token.
- Register on login, app start and token refresh, regardless of notification permission.
- Log out removes the token only if it is the registered one (S-13 hook).

Acceptance:
- [ ] A new registration replaces the user's previous token.
- [ ] A token moves to the latest account that registers it (pgTAP).
- [ ] Online log out removes this device's token and never a newer device's.
- [ ] Users can't read others' tokens.

Covers: AU13, PN10

## S-36: Edge Function and message push
Labels: area:push
Blocked by: S-21, S-35
Read: PRD 3.5; Q27, Q29, Q62, Q63, Q71

Scope:
- Trigger on message insert calls the function via `pg_net` with a shared secret.
- Function sends one high-priority data-only message to the recipient: type, recipient ID, sender ID, sender name, conversation ID, truncated text.
- Delete invalid tokens; failures are dropped.
- Deno tests with a mocked FCM client, run in CI.

Out of scope: friend events (S-37), client handling (S-38).

Acceptance:
- [ ] The recipient, never the sender, gets the payload; no token is a no-op.
- [ ] Text over 100 characters is cut and gets an ellipsis.
- [ ] An invalid-token response deletes the row.
- [ ] Calls without the secret are rejected.
- [ ] A failing function never fails or delays the insert.

Covers: PN1, PN11, PN12, PN15

## S-37: Friend request pushes
Labels: area:push
Blocked by: S-15, S-36
Read: PRD 3.5; Q14, Q26, Q28

Scope:
- Triggers for request created and request accepted, including the crossing case (earlier requester gets "accepted").

Acceptance:
- [ ] A request pushes the recipient.
- [ ] Accept and crossing send push "accepted" to the requester only.
- [ ] A crossing send does not push "request received".
- [ ] Decline, cancel and unfriend push nobody.

Covers: FR4, FR6, FR7, FR8, FR9, FR12, PN2, PN12, PN15

## S-38: Building notifications on the device
Labels: area:push
Blocked by: S-36
Read: PRD 3.5; Q27, Q28, Q62, Q65; PNGs `notifications_shade`, `notifications_lock-private`

Scope:
- Background handler with flutter_local_notifications; channels "Messages" and "Friend requests" created at first launch.
- One notification per chat (tag = conversation ID); friend notifications stay separate.
- Private lock-screen version; foreground ignores; show only if the recipient is the logged-in user.

Acceptance:
- [ ] A backgrounded app shows the right title, text and channel for each type.
- [ ] A second message in a chat replaces the first; two friend requests stay separate.
- [ ] Lock-screen versions contain no names or text.
- [ ] Nothing shows in the foreground.
- [ ] A payload for another or no logged-in user shows nothing.

Covers: PN3, PN4, PN7, PN13, PN14

## S-39: Tap routing and clearing
Labels: area:push
Blocked by: S-30, S-37, S-38
Read: PRD 3.5; Q28

Scope:
- Message tap opens the chat, warm and cold, building it from the payload if uncached.
- Friend pushes open the Friends tab. No session goes to Login and drops the tap.
- Opening a chat cancels its notification.

Acceptance:
- [ ] A message tap opens the chat from background and from a cold start.
- [ ] An uncached conversation opens and fills in after catch-up.
- [ ] A friend notification tap opens Friends.
- [ ] Opening a chat by any route clears its notification.
- [ ] Without a session, a tap lands on Login.

Covers: PN5, PN6, MS20

## S-40: Notification permission
Labels: area:push
Blocked by: S-12, S-38
Read: PRD 3.5; Q26, Q64; PNGs `permission_*`, `settings_notifications-off`

Scope:
- Explanation screen once, on first Chats visit after sign-in or verification, Android 13+ only.
- Settings row when notifications are off, opening system notification settings.

Notes: Android 10-12 behavior is checked on the real-phone list, not here.

Acceptance:
- [ ] On API 34 the screen appears once; "Turn on" shows the system prompt.
- [ ] "Not now" or a denial never asks again.
- [ ] With notifications off the app works and Settings shows the row.
- [ ] The row disappears after enabling and returning to the app.

Covers: PN8, PN9
