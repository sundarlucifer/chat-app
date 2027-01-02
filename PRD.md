# PRD: Dusk Chat

Output of workflow step 2 (PRD). Decisions are in `ALIGNMENT.md`, cited as (Qn); follow the citation for rationale and mechanism. This file is written for agents (Steps 3 and 4), not for human readers: it uses precise technical terms and implementation constraints wherever they remove ambiguity. It still avoids prescribing code structure that `ALIGNMENT.md` (Q36) or the stories decide.

## Status (update after each confirmed feature)

To resume in a fresh session: read this file, then continue with the first feature marked TODO. Draft one feature at a time, get the user's confirmation, then write it here. Don't start Step 2.5 or Step 3 and don't commit until told.

- [x] 1. Overview
- [x] 2. Scope
- [x] 3.1 Auth & profile
- [x] 3.2 Friends
- [x] 3.3 1:1 messaging
- [x] 3.4 Offline support
- [x] 3.5 Push notifications
- [x] 3.6 Read receipts
- [x] 4. Cross-cutting rules
- [x] 5. Open questions (consolidated)

Conventions: write for an agent. Be explicit and testable, name the mechanism (e.g. push token, outbox, Supabase setting) when it matters, and keep each feature section self-contained since a fresh session reads one section at a time (Q40). Screen names are the canonical list for design (Step 2.5) and stories (Step 3). Each feature lists screens with all states, flows and rules, and acceptance criteria as testable checkboxes.

---

## 1. Overview
A 1:1 text chat app for Android. Two people who have added each other as friends can message, including offline, and get push notifications and "Seen" read receipts. It's a learning project, not for publication. **Done for v1** means daily-usable: it's deployed to a hosted environment, passes the real-phone checklist, and a friend can install it (Q1, Q4). Every feature includes its error, empty and loading states.

## 2. Scope
**In v1:** auth with email verification and password reset, friend requests, 1:1 text messaging, offline support, push notifications, read receipts, dark theme only.
**Out:** group chats, media or voice messages, calls, typing indicators, online/last seen, reactions, replies, in-chat search, muting, blocking, account deletion, profile photos, iOS/web, localization (Q43); stacked message notifications, planned for v2 (Q85). A web build exists for development only (Q78).
**Platform:** Android 10 (API 29) and up (Q3).

---

## 3.1 Feature: Auth & profile

**Summary:** Sign up by verifying an email with a 6-digit code and then choosing a password, display name and permanent @username; log in and out, reset a forgotten password, and view or edit the profile in Settings. (Q5, Q7, Q8, Q9, Q29, Q44-Q48, Q73-Q76)

### Screens and states

| Screen | States |
|---|---|
| **Splash** | Checking the stored session. Leads to Login, to Chats if a valid session of a finished account exists, or to Account details if the session's account has no profile. |
| **Sign up** (step 1, email) | Default; field error; submitting; offline; server error; email already registered |
| **Verify email** (step 2) | Default; submitting; wrong code; expired code; resend sent; resend cooldown (60 s countdown); offline; server error |
| **Account details** (step 3) | Default; field errors; username taken; submitting; offline; server error |
| **Login** | Default; submitting; invalid credentials; offline |
| **Forgot password** | Default (email); submitting; offline |
| **Reset code + new password** | Default; submitting; wrong or expired code; weak password; resend cooldown; offline |
| **Settings** | Default; editing display name; saving; display-name validation error; offline (save disabled); "Notifications are off" row; logging out; log-out failed (offers "Log out anyway") |

### Flows and rules
- **Sign up, step 1:** the user enters an email. The app calls `is_email_registered`; if false it requests a code with `signInWithOtp` (creating the user) and goes to Verify email. (Q73)
- **Email already registered:** if the email belongs to a finished account (verified, with a profile), step 1 shows "already registered" with a way to go to Login, and sends no code. There is no login by code. (Accepted that this reveals which emails have accounts, Q44, Q74.)
- **Sign up, step 3:** Account details takes password (min 8), display name (1-30 chars, trimmed) and @username (3-20 chars, `a-z 0-9 _`, auto-lowercased). Submit sets the password (`updateUser`; `same_password` from an earlier attempt counts as success), then calls `complete_profile`, which returns `created`, `already_set_up` (also success) or `username_taken`. Then the app is entered. (Q73)
- **Unfinished signup:** a verified account without a profile resumes at Account details, either from a restored or new session (Splash, Login, Forgot password) or by entering the email again in step 1 and verifying a new code. "Use a different email" signs out locally and returns to step 1; it is disabled while Account details is submitting, so a sign-out can't race `complete_profile` and leave the username reserved under the abandoned email. (Q73)
- **Username:** unique and permanent, and reserved only at the final submit. An account without a profile is invisible (not searchable, can't receive requests). Unfinished accounts are never cleaned up.
- **Verify email:** the user types a 6-digit code and can resend it. Resend has a 60 s cooldown with a visible countdown and no maximum count (Q45). A code is valid for 1 hour (Q46). Implementation constraint: set `auth.email.otp_expiry = 3600` explicitly in the Supabase config (local `config.toml` and the hosted project), and don't rely on the default, since the docs disagree on it and the value has been reported to reset after migrations. Add a check (test or deploy-checklist item) that confirms the value in both environments. Verifying leads to Account details, or into the app if the account already has a profile (for example, finished on another device while the code screen was open). The server can't tell a wrong code from an expired one, so the app records when it last sent a code: a rejection more than 1 hour after that shows "expired", otherwise "wrong" (Q76). Resend is `signInWithOtp` again. The `confirmation` and `magic_link` email templates both carry the code, locally and hosted.
- **Login:** email and password. Multiple devices can be logged in at once on normal sessions (Q8). If the session refresh is rejected, the app goes to Login and keeps the outbox (Q21).
- **Forgot password:** the user enters their email, receives a 6-digit code (same expiry and resend rules as verification), enters it, and sets a new password (min 8). Other sessions stay signed in. The code gives a session before the new password is set, so abandoning midway leaves the user signed in. This is accepted (Q7). The new password is set by a database function, not the auth API (Q77). There is no change-password screen while logged in.
- **Settings:** shows the editable display name (same 1-30 rule as signup, with inline errors), the read-only @username and email, a "Notifications are off" row (shown only when permission is denied, and it opens system settings), Log out, and the app version. Editing the display name needs a connection.
- **Log out:** normally needs a connection so the push token is removed. If offline or the request fails, the user gets a "Log out anyway" option, which wipes local data and signs out locally. If there are unsent messages, the user confirms first ("2 messages won't be sent"). Logging out then wipes the local database (Q29).

### Acceptance criteria
- [ ] Account details rejects a username outside 3-20 chars or with characters other than `a-z 0-9 _`, an uppercase input is lowercased, and a taken username shows an error.
- [ ] Account details rejects a password under 8 chars and a display name that is empty after trimming or longer than 30 chars.
- [ ] Signup with the email of a finished account shows an explicit "already registered" error with a route to Login, and sends no code.
- [ ] After entering an email, the user sees the code screen, and a valid 6-digit code verifies the email and opens Account details; submitting it creates the account and enters the app.
- [ ] A wrong code and an expired code (older than 1 hour) each show a distinct error.
- [ ] `auth.email.otp_expiry` is pinned to 3600 in local config and verified on the hosted project.
- [ ] Resend sends a new code and disables the button with a 60 s countdown. There's no limit on the number of resends.
- [ ] An unfinished account can't be found by search or sent a friend request.
- [ ] A verified but unfinished signup resumes at Account details, from a stored session or from the email step.
- [ ] No profile can be created before the email is verified, and a password set before verification stops working once it is.
- [ ] Login with wrong credentials shows an error.
- [ ] Forgot password, code, then new password (min 8) works, and the user ends up signed in. Other sessions are unaffected.
- [ ] Log out online removes the push token (only if it's the one registered), wipes the local DB, and shows Login.
- [ ] Log out offline or on failure offers "Log out anyway", which wipes local data and signs out. With unsent messages, a confirmation shows the count first.
- [ ] The display name can be edited online, validates inline (1-30 chars, trimmed), and is disabled with an offline state when offline.
- [ ] The username and email are read-only in Settings.
- [ ] A rejected session refresh sends the user to Login and the outbox survives.
- [ ] All screens are dark-only.

### Decisions made while writing this PRD
Settled during PRD review and recorded in `ALIGNMENT.md`: already-registered email (Q44), resend cooldown (Q45), code validity of 1 hour (Q46), inline display-name validation (Q48). Changed after Stories: verify-email-first signup (Q73, which drops the unverified login of Q47), existing accounts (Q74), passwords set before verification (Q75), wrong vs expired codes (Q76).

---

## 3.2 Feature: Friends

**Summary:** Users find each other by exact @username, send friend requests, and manage requests and friendships. Only friends can message (Q11). Actions: send, cancel, accept, decline, unfriend (Q12). No blocking in v1. (Q9-Q15, Q19, Q21, Q26, Q28, Q36, Q49-Q53)

### Screens and states

| Screen | States |
|---|---|
| **Friends tab** (Incoming requests with badge, Outgoing requests, Friends) | Loading (first load with empty cache); empty (no friends, no requests); populated; Incoming and Outgoing hidden when empty (Q49); Friends section empty state with "Add friend" action; offline (cached data readable, actions show an offline state); error; action in progress (per-row spinner); "Request no longer exists" notice |
| **Add friend** (username search) | Idle; invalid format (inline error, no network call); searching; offline; error; result variants below |
| **Unfriend confirmation dialog** | Confirm / cancel; in progress; offline; error |

**Search result variants (Q10, Q13, Q14, Q52):**
- Found, no relation: user card with a "Send request" button.
- "No user found": covers nonexistent and unfinished accounts.
- "That's you".
- "Already friends".
- Outgoing request pending: shows "Pending" and a Cancel button.
- Incoming request pending: shows Accept and Decline, same behavior as in the Incoming list (shared implementation).

**Row content:** every row shows an initials avatar, the display name and the @username. Incoming rows have Accept and Decline. Outgoing rows have "Pending" and Cancel. Friend rows open the chat on tap, and long-press opens Unfriend (Q15).

**Ordering (Q50):** friends sorted case-insensitively by display name (A-Z); incoming and outgoing requests newest first.

### Flows and rules
- **Search input (Q51):** strip a leading "@" and lowercase. Input not matching 3-20 chars of `a-z 0-9 _` shows an inline format error with no network call. Valid input is searched exactly and case-insensitively (Q10).
- **Send:** creates one pending request, and the recipient gets a push ("Alex sent you a friend request", Q26). The server allows one pending request per sender-recipient pair (Q13). Re-requesting is allowed at any time after a decline, cancel or unfriend. Sending to yourself, to a friend, or to an unfinished account is rejected server-side as well as by client checks.
- **Crossing requests (Q14):** if A sends while B already has a pending request to A, both become friends at once and both requests are removed. B gets the "accepted" push. This runs as one atomic server-side function, so two simultaneous sends produce one friendship.
- **Cancel (sender):** deletes the pending request, with no push. If the request is already gone, show "Request no longer exists" and refresh the list (Q13).
- **Accept (recipient):** creates the friendship, removes the request, and sends the sender an "accepted" push ("Alex accepted your friend request"). If the request is gone, show "Request no longer exists" and refresh (Q53).
- **Decline (recipient):** deletes the request with no push to the sender. The request just disappears from their outgoing list (Q13). Same missing-request handling as Accept (Q53).
- **Unfriend:** requires a confirmation dialog, from the Friends row long-press or the chat app-bar menu (Q15). It ends messaging both ways and keeps history. The chat stays listed, read-only, and its composer is replaced by "You can't message this person" (Q21). The other person gets no push and no notice, and the app never says they were unfriended (Q21, Q26).
- **Connection:** search and all friend actions need a connection and show an offline state otherwise. Cached friends and requests are readable offline (Q19).
- **Visibility:** unfinished accounts (no profile) never appear in search or receive requests (Q9, Q10, Q73). There is no way to list or browse profiles, so RLS must not allow clients to read all profiles (Q10). Outside that exact search, a client can read the name and username only of itself, its friends, users with a pending request to or from it, and users it shares a conversation with, also after unfriending (Q79).
- **Live updates:** the Friends tab badge (incoming count) and the lists update live through Realtime while the app is in the foreground, with a catch-up fetch on resume and reconnect (Q28, Q36). The live signal is a database-trigger broadcast to a private per-user topic (Q80). A friend renaming themselves can reorder the list after the next sync (Q50).
- **Navigation:** tapping a friend-request or "accepted" push opens the Friends tab (Q28).

**Implementation constraints:**
- Send (including the crossing case) and accept are server-side functions that run atomically; clients can't insert friendships directly.
- RLS lets a user read only requests and friendships they are part of.
- Friendship enforcement on message inserts belongs to 3.3 Messaging (Q11).
- Every RLS policy and DB function needs a pgTAP test (Q38).
- Friends and requests are cached in Drift and updated from the sync layer (Q36).

### Acceptance criteria
- [ ] Search is exact and case-insensitive, and returns the user, "No user found", "That's you", "Already friends", or the pending state.
- [ ] A leading "@" is stripped, and input outside 3-20 chars of `a-z 0-9 _` shows an inline error with no network call.
- [ ] Unfinished accounts are never returned by search or accepted as request recipients.
- [ ] Sending a request creates one pending request and pushes the recipient. A second pending request for the same pair is rejected.
- [ ] Re-requesting works after a decline, cancel and unfriend.
- [ ] Crossing requests make them friends immediately, remove both requests, and push "accepted" to the earlier requester. Simultaneous sends produce exactly one friendship (tested).
- [ ] Cancel removes the request without any push. Cancelling a missing request shows "Request no longer exists" and refreshes.
- [ ] Accept creates the friendship, removes the request, and pushes the sender. Accepting or declining a missing request shows "Request no longer exists" and refreshes.
- [ ] Decline removes the request, sends no push, and the request vanishes from the sender's outgoing list.
- [ ] A search result for a user with an incoming request shows Accept and Decline, which behave the same as in the Incoming list.
- [ ] Unfriend asks for confirmation from both entry points. Afterwards messaging is blocked both ways, history is kept, and the chat is read-only for both.
- [ ] Unfriend sends no push and shows no "unfriended" message to the other person.
- [ ] All friend actions and search show an offline state when offline. Cached lists stay readable.
- [ ] Incoming and Outgoing sections are hidden when empty, and the Friends section shows an empty state with an "Add friend" action.
- [ ] Friends are sorted A-Z case-insensitively by display name, and requests newest first.
- [ ] The Friends tab badge shows the incoming request count and updates live and after a catch-up fetch.
- [ ] A client can't list other users' profiles or read requests it isn't part of (RLS tests).

### Decisions made while writing this feature
Recorded in `ALIGNMENT.md`: hidden empty sections (Q49), sort order (Q50), search input handling (Q51), Accept/Decline in search results (Q52), missing-request notice for accept and decline (Q53, assumed).

---

## 3.3 Feature: 1:1 messaging

**Summary:** Friends exchange plain-text messages in a per-pair conversation. Messages are ordered by a server-assigned sequence number, are immutable, and can be written offline (queued in the outbox; offline behavior details are in 3.4). Read pointers and "Seen" are in 3.6; push is in 3.5. (Q11, Q15-Q18, Q20-Q23, Q28, Q54-Q57)

### Screens and states

| Screen | States |
|---|---|
| **Chats tab** | Loading (first load, empty cache); empty (no conversations, with a hint pointing to Friends); populated; offline (cached data readable); error |
| **Chat** | Loading (first open, empty cache); empty (friend with no messages yet); populated; loading older (scroll-up page, with spinner at top); load-older error (retry affordance); offline; read-only (not friends, composer replaced by "You can't message this person"); "New messages" pill; message long-press menu |
| **Message bubble states** | Sent; pending (clock icon, no time); failed (red "!", discard option); "Seen" label is in 3.6 |

**Chats row content (Q15, Q54):** initials avatar, display name, preview of the newest local message (text, single line, ellipsized; own messages not prefixed), time of that message, and an unread count badge from the server (capped at "99+" in display). Pending preview shows a clock icon and failed a red "!" before the text; the row time is the local creation time until the server time is known. Rows are sorted by newest message time, newest first. Tapping opens the Chat.

**Chat layout (Q55):** newest message at the bottom; own messages right, theirs left. Centered day separators in device local time (Today, Yesterday, weekday within 7 days, otherwise a date). Each bubble shows its server receive time as HH:mm following the device 12h/24h setting. The app bar shows the friend's display name with their @username as a muted second line under it, styled like the Friends row, in every chat, read-only ones included (Q81), and, when they are still a friend, a menu with Unfriend (Q15, confirmation as in 3.2). The Chats list shows no username.

**Composer (Q17, Q56):** multiline text field, grows to about 6 lines then scrolls, hard cap at 4,000 characters, counter shown from 3,800. Send button disabled while the trimmed text is empty. Enter inserts a newline. Leading and trailing whitespace is trimmed on send; emoji and line breaks are kept.

### Flows and rules
- **Opening a chat:** from a Chats row, from a Friends row (Q15), or from a message push (Q28). A friend with no messages opens an empty Chat with a "Say hi" state. No conversation row exists on the server until the first message is sent.
- **Conversation ID (Q15):** derived deterministically from the two sorted user IDs (e.g. a UUIDv5 or equivalent; the stories pick one). The client sends it with the first message and the server upserts the conversation, so simultaneous first messages from both users never create duplicates.
- **Send:** writes the message to the Drift outbox with a client-generated message ID and shows it immediately as pending at the bottom. The outbox sends messages one at a time per chat, oldest first (Q18). On success the message takes its server sequence number and receive time and becomes sent. Resending with the same ID never creates a duplicate (Q19).
- **Ordering (Q18):** by per-conversation sequence number assigned by the server in the insert (counter on the conversation row, row locked). Unsent messages stay at the bottom in the order written. The displayed time is the server receive time.
- **When the outbox runs (Q20):** on app open or resume, and on reconnect while the app is running; also immediately after Send when online. No background sending. A message that can't be sent for any reason other than the permanent rejections below stays pending and is retried at those moments. It never becomes failed.
- **Permanent failures (Q21):** only a server rejection because the users are not friends, or a validation rejection (empty, over 4,000 characters). The message becomes failed, is not retried, and stays failed even if the users become friends again. An expired session is refreshed and retried. If the refresh is rejected, go to Login and keep the outbox.
- **Discard (Q16, Q20, Q21):** long-press on a pending or failed message offers Discard, which removes it from the local device only.
- **Copy (Q16):** long-press on any message offers Copy text. There is no edit and no delete for everyone; sent messages are immutable, and sync is append-only.
- **Links (Q17):** URLs in messages are tappable and open in the browser.
- **Read-only chat (Q21):** as soon as the cached friendship is gone, the composer is replaced by "You can't message this person", for both sides, without saying they were unfriended. History stays visible. If they become friends again, the composer returns.
- **Friendship enforcement (Q11):** the server rejects message inserts unless the two users are friends. The client check is only for UX.
- **History and paging (Q22):** a fresh device downloads the latest ~50 messages per conversation, and the Chats tab lists only conversations that have messages. Older pages (~50) load on scroll-up and are then cached. After being offline, a device fetches messages with a sequence number above its newest cached one, paged, with no gaps. Conversations list and unread counts come from the server.
- **Live updates (Q36):** new messages and unread counts update through Realtime while the app is in the foreground, with a catch-up fetch on resume and reconnect. Database triggers broadcast to a private per-user topic; no `postgres_changes` table subscriptions (Q80). UI reads only from Drift streams.
- **Chats tab badge (Q84):** the number of chats with unread messages, from the cached unread counts, styled like the Friends tab badge. Capped at "99+" like the unread badge on chat rows (the Friends tab badge keeps its cap of "999+"), hidden at zero, and shown offline too. It updates live with the rows. Screen readers read it with the tab as "3 chats with unread messages" ("1 chat with unread messages" for one).
- **New messages while scrolled up (Q57):** the list doesn't move; a floating "New messages" pill with a count jumps to the bottom. Auto-scroll happens only when already at the bottom or after the user sends. Messages aren't marked read until the bottom is reached (Q24).
- **Notification clearing (Q28):** opening a chat clears its notification.
- **Offline:** cached chats are readable and messages can be written (queued). Friend actions from the app bar need a connection (3.2).
- **Code structure (Q31, Q36):** all reading and writing of message bodies goes through one repository layer.

**Implementation constraints:**
- Message insert is a server-side checked path: friendship check, 4,000-character and non-empty validation, counter increment on the conversation row, idempotent on client message ID.
- RLS lets a user read only conversations and messages they are part of.
- The `profiles` select policy also covers users who share a conversation, also after unfriending, so the read-only chat can show the other person's name and username (Q79).
- Every RLS policy and DB function needs a pgTAP test (Q38), including concurrent inserts producing consecutive sequence numbers and a duplicate client ID producing one row.

### Acceptance criteria
- [ ] Chats lists only conversations with at least one message (including local unsent-only ones), newest first, with preview, time and server-derived unread count.
- [ ] A pending or failed newest message shows its state icon in the row preview, and the row time is the local creation time until sent.
- [ ] Opening a friend with no messages shows an empty Chat, and no conversation exists on the server until the first send.
- [ ] Two users sending the first message simultaneously end up in one conversation (tested).
- [ ] Sending shows the message immediately as pending, then sent with the server time. Retrying the same client ID never creates a duplicate.
- [ ] Messages appear in the same order on both devices, by server sequence number. Concurrent inserts get consecutive, commit-ordered numbers (pgTAP).
- [ ] Unsent messages stay at the bottom in write order and are sent one at a time per chat, oldest first.
- [ ] A message that fails for a network error, timeout, 5xx or unknown error stays pending and is retried on open, resume and reconnect, and never becomes failed.
- [ ] A not-friends or validation rejection makes the message failed, not retried, and discardable. It stays failed after re-friending.
- [ ] Long-press on a pending or failed message offers Discard (local only). Long-press on any message offers Copy. No edit or delete for everyone exists.
- [ ] A message of 4,001 characters can't be typed, and the server rejects it. A whitespace-only message can't be sent. Surrounding whitespace is trimmed. Emoji and line breaks are kept.
- [ ] The counter shows from 3,800 characters, and Enter inserts a newline.
- [ ] Day separators and HH:mm times display in device local time and format. Pending messages show no time.
- [ ] URLs are tappable and open in the browser.
- [ ] After an unfriend (either direction) the chat stays listed, history is visible, and the composer is replaced by "You can't message this person" without any "unfriended" wording. The composer returns on re-friending.
- [ ] The server rejects a message insert from a non-friend (pgTAP).
- [ ] A fresh device loads the latest ~50 messages per chat, older pages load on scroll-up, and after being offline the missing messages are fetched with no gaps.
- [ ] Incoming messages and unread counts update live in the foreground and after a catch-up fetch on resume and reconnect.
- [ ] The Chats tab badge shows the number of chats with unread messages (not messages), updates live on both tabs, works offline, caps at "99+" and is hidden at zero.
- [ ] A screen reader reads the Chats tab badge with the tab as "3 chats with unread messages", or "1 chat with unread messages" for one.
- [ ] Scrolled up in an open chat, an incoming message doesn't move the list and shows a "New messages" pill with a count. At the bottom, or after the user sends, the list auto-scrolls.
- [ ] Opening a chat clears its notification.
- [ ] A rejected session refresh sends the user to Login and the outbox survives.
- [ ] A client can't read conversations or messages of others (RLS tests).

### Decisions made while writing this feature
Recorded in `ALIGNMENT.md`: chats-list preview with unsent messages (Q54), timestamps (Q55), composer limits (Q56), new messages while scrolled up (Q57), the @username in the chat app bar (Q81).

---

## 3.4 Feature: Offline support

**Summary:** Cached chats and friends are readable offline; messages are the only queued write. Everything else needs a connection and shows an offline state. This section defines the cross-cutting offline mechanics; message-specific rules (states, failures, discard) are in 3.3. (Q19-Q24, Q29, Q36, Q58-Q61)

### Screens and states
No new screens. Adds these states to existing ones:

| Where | State |
|---|---|
| **Chats, Friends, Chat** | "No connection" banner (offline); "Reconnecting..." banner (online again, catch-up running); hidden otherwise (Q58) |
| **Chat** | Pending messages with clock icon; composer remains enabled offline |
| **Add friend, friend actions, Settings display name, Log out, Forgot password, Sign up, Login, Verify, Account details, Reset** | Per-screen offline state as listed in 3.1 and 3.2 |

### Flows and rules
- **Offline definition (Q59):** offline when the OS reports no network, or a request or the Realtime connection fails with a network error. Any successful request clears it. Don't treat OS connectivity alone as online.
- **Readable offline (Q19):** conversations, messages (as cached) and friends/requests come from Drift. UI reads only Drift streams, so screens render the same offline as online; they don't show loading spinners for cached data.
- **Queued writes (Q19):** the only queued write is sending a message (outbox in Drift, client-generated message IDs). Friend actions, user search, profile edits, log out and all auth steps need a connection. Read pointer updates are not queued (Q24, see 3.6).
- **When sync runs (Q20, Q36):** on app open/resume and on reconnect while running: (1) flush the outbox, one at a time per chat, oldest first; (2) catch-up fetch of friends, requests, conversations and messages with sequence above the newest cached, paged, no gaps (Q22). No background sending or syncing while the app is closed.
- **Retry policy (Q21):** every failure outside the permanent allowlist (not friends, validation) stays pending and retries at the sync moments above. Lost responses retry with the same client ID and never duplicate (Q61). An expired session is refreshed and retried; a rejected refresh goes to Login and keeps the outbox.
- **Banner behavior (Q58):** "No connection" while offline. On reconnect show "Reconnecting..." until the catch-up fetch completes, then hide. If the catch-up fails with a network error, the app is offline again.
- **Realtime (Q36):** subscriptions may drop silently, so a catch-up fetch also runs on resume and whenever Realtime reconnects.
- **Local limits (Q60):** no cap on outbox or cache. Data is wiped only on logout (Q29).
- **Logout with unsent messages (Q29):** confirm first with the count; "Log out anyway" works offline, wipes the DB and discards the outbox.
- **App killed with pending messages:** the outbox persists in Drift and is flushed on next open.
- **Auth offline:** a stored valid session opens the app offline without a network check, to Chats for a finished account and to Account details if the account has no profile (Q73, 4.6). Expired access tokens are refreshed when online.

### Acceptance criteria
- [ ] With airplane mode on, the app opens to cached Chats, a cached Chat and cached Friends, with no spinners and the "No connection" banner.
- [ ] Offline, sending queues messages as pending in write order; they send on reconnect in that order, without duplicates.
- [ ] Killing the app with pending messages and reopening online sends them.
- [ ] A response lost mid-send results in exactly one message on the server after the retry (tested with the same client ID).
- [ ] Offline, friend actions, search, display-name edit, log out and auth steps show their offline state and no network error crash.
- [ ] Dead Wi-Fi (OS online, requests fail) is treated as offline and shows the banner.
- [ ] On reconnect the banner shows "Reconnecting..." until the catch-up fetch finishes, then hides.
- [ ] After being offline, messages, requests and friendships changed meanwhile appear after the catch-up, with no gaps.
- [ ] A dropped Realtime subscription is repaired by a catch-up fetch on reconnect and on resume.
- [ ] A rejected session refresh while offline-then-online goes to Login and keeps the outbox.
- [ ] No sending or syncing happens in the background while the app is closed.
- [ ] "Log out anyway" works offline and wipes data after the unsent-count confirmation.

### Decisions made while writing this feature
Recorded in `ALIGNMENT.md`: offline banner (Q58), detection (Q59), no local limits (Q60), unknown-result retry (Q61).

---

## 3.5 Feature: Push notifications

**Summary:** Three events push to the recipient's most recently opened device: new message, friend request received, friend request accepted. A Supabase Edge Function sends data-only FCM messages and the app builds the notifications itself. While the app is in the foreground, a push shows an in-app notification instead of an Android one. (Q4, Q8, Q14, Q26-Q29, Q62-Q65, Q83)

### Screens and states

| Screen | States |
|---|---|
| **Notification permission explanation** (shown once, Android 13+ only) | Default (explanation, "Turn on" and "Not now"); system prompt showing (after "Turn on") |
| **Settings** (adds to 3.1) | "Notifications are off" row visible when notifications are disabled for the app (any Android version); hidden otherwise. Tapping opens the app's system notification settings. |
| **In-app notification** (over any screen after login, foreground only) | Message; friend request; friend request accepted. Long text and long names ellipsize. Designs: `in-app_*` |

**Notification types (Q27, Q28, Q65):**

| Type | Channel | Title / text | Replacement | Tap opens |
|---|---|---|---|---|
| New message | Messages | `<display name>` / message text truncated to 100 chars plus an ellipsis if cut (Q63) | One per chat (tag = conversation ID); the newest message replaces the previous one | That Chat |
| Friend request received | Friend requests | "`<name>` sent you a friend request" | One per request, never replaced | Friends tab |
| Friend request accepted | Friend requests | "`<name>` accepted your friend request" | One per event, never replaced | Friends tab |

Lock screen: each notification has a private version with no names or text ("New message", "Friend request"), used when Android hides sensitive content (Q27).

### Flows and rules
- **Triggers (Q26):** message inserted (3.3), request created (3.2, non-crossing), request accepted (3.2, including the crossing case, where the earlier requester gets the "accepted" push). Never for decline, cancel or unfriend. A message is never pushed to its sender.
- **Server path (Q62):** a database event invokes the Edge Function, which looks up the recipient's push token and sends one FCM data message. The call must never block or fail the originating insert; a failed push is dropped, with no retry queue and no user-visible error. The FCM service account key lives in Edge Function secrets, and the function accepts only calls from the database trigger (shared secret or equivalent).
- **Payload:** data-only, high priority. Fields: type, display name of the sender (current at send time), sender user ID, conversation ID (messages), text (messages, already truncated, Q63). No other message data.
- **Token registration (Q8, Q64):** one push token per user, last app start wins. A logged-in, online app registers its FCM token on login, on every app start and on FCM token refresh, whether or not notifications are allowed. Registering deletes any other user's row with the same token. Logout removes the token only if it is the one registered (3.1).
- **Invalid tokens (Q29):** when FCM reports a token as unregistered or invalid, the Edge Function deletes that row.
- **Permission (Q26, Q64):** on Android 13+ the first time the user reaches the Chats tab after signing in or finishing signup, show the explanation screen once. "Turn on" triggers the system prompt; "Not now" and a system denial both end the ask for good. On Android 10-12 no prompt or explanation is shown. If notifications are off, the app works normally and Settings shows the row.
- **Foreground (Q28, Q83):** for push, "in the foreground" means that FCM hands the push to the foreground handler (`FirebaseMessaging.onMessage`). The plugin decides this natively (device unlocked and the app process at foreground importance), not from the Flutter lifecycle, so the app can be `inactive` then (e.g. notification shade open): don't require `resumed`. Such a push never shows an Android notification. It shows an in-app notification, by the rules below. Live Realtime updates cover the badges, lists and unread counts (3.2, 3.3).
- **In-app notification, when shown (Q83):** the source is the FCM data message received in the foreground, with the same parsing as in the background. It is dropped when any of these is true:
  - It can't be parsed, nobody is logged in, or the recipient isn't the logged-in user.
  - FCM's sent time is more than 1 minute ago. This keeps pushes that were queued during a disconnect from showing one by one. A missing sent time counts as recent.
  - It is a message and its chat or the Chats tab is the current screen, or it is a friend event and the Friends tab is. Dialogs and menus don't change the current screen. A chat counts as current at any scroll position (the "New messages" pill covers that case).
  - The current screen is one from before home (splash, login, signup, verify email, account details, password reset) or the notification permission explanation.
- **In-app notification, content:** the sender's small avatar and display name, then the message text from the payload (at most 2 lines), or "Sent you a friend request" / "Accepted your friend request". Line breaks in the text show as spaces. An empty sender name uses the same fallback as the Android notification.
- **In-app notification, behavior:** it floats below the status bar, above everything including dialogs, menus and the keyboard, without moving the layout, taking focus or closing the keyboard. Only the card itself takes touches.
  - It hides 4 seconds after it appears. Touching it pauses the countdown, and releasing without a tap or dismiss restarts the full 4 seconds. With a screen reader on, it stays until it is dismissed or replaced.
  - Swipe up dismisses it; a short or sideways drag springs back.
  - A newer one replaces it at once and restarts the 4 seconds. One that arrives during a touch is held, only the newest if several, and replaces it on release. If the touch ends in a dismiss, the held one shows next; if it ends in a tap, the held one is dropped. There is no other queue.
  - It also hides when the user reaches a screen where it would not be shown, when the app is no longer visible (lifecycle `hidden` or `paused`, not `inactive`), and on logout. A held one is dropped in the same cases.
  - One light haptic plays when it appears or is replaced, following the phone's touch feedback setting. No sound.
  - Screen readers announce it once as a live region: name, then text. It is a button with a dismiss action.
  - With the system's animations off, it appears and hides without moving.
- **In-app notification, tap (Q28, Q83):** same routing as a tap on the Android notification, including closing open dialogs and menus, and ignoring the tap while the screen is busy (logging out). It hides on tap.
- **Background and killed app:** the background handler builds the notification from the data message. A force-stopped app receives nothing (Q62, accepted).
- **Replace and clear (Q28):** a new message in a chat replaces that chat's notification. Opening a chat (on screen, in the foreground) cancels its notification. Tapping a notification dismisses it.
- **Tap routing (Q28):** a message tap opens that Chat, from a cold start too. If the conversation or friend isn't cached yet, the Chat opens from the payload (conversation ID, sender ID and name) and the catch-up fetch fills it in. A friend request or accepted tap opens the Friends tab. If there is no valid session, the app goes to Login and the tap is dropped.
- **Account switch on a device (Q8):** a push for a user who has since logged out is possible until the token is taken over (Q29, accepted). The app shows a notification only if a user is logged in and the payload's recipient is that user; otherwise it is dropped silently.
- **Channels (Q65):** "Messages" and "Friend requests", created at first launch, so the user can silence one in system settings.

**Implementation constraints:**
- The Edge Function needs tests with a mocked FCM client: each trigger sends one message with the right payload, no push for decline/cancel/unfriend, truncation at 100 chars, an invalid-token response deletes the row, a missing token is a no-op.
- Real delivery (killed app, lock screen, OEM behavior) is checked manually, at the real-phone checklist (Q4). Emulators need Google Play system images.
- The Firebase project must exist before the push tickets (prerequisite in `ALIGNMENT.md`).

### Acceptance criteria
- [ ] A new message pushes the recipient (not the sender) as "`<name>`: text" with text cut to 100 chars plus an ellipsis when longer.
- [ ] A friend request pushes the recipient, and an accept (including crossing requests) pushes the requester. Decline, cancel and unfriend push nobody.
- [ ] Several messages in one chat leave one notification showing the newest. Friend request notifications each stay separate.
- [ ] No Android notification is shown while the app is in the foreground. Badges and unread counts still update live.
- [ ] In the foreground, a new message shows an in-app notification with the sender and text on Friends, Settings, Add friend and other chats, and none in its own chat or on the Chats tab.
- [ ] In the foreground, a received request and an accepted request show an in-app notification on every screen after login except the Friends tab.
- [ ] None is shown on the screens before home, on the permission explanation, for another account, or for a push sent more than 1 minute ago.
- [ ] Tapping an in-app message notification opens that chat; tapping a friend one opens the Friends tab. An open dialog or menu is closed.
- [ ] It hides after 4 seconds (paused while touched, the full 4 seconds again on release; with a screen reader on it doesn't time out), on swipe up, on reaching a screen where it would not be shown, when the app is no longer visible (not on `inactive`) and on logout. A newer one replaces it and restarts the time; during a touch it waits for the release, and a tap drops it.
- [ ] It doesn't move the layout, take focus or close the keyboard, and the screen around it stays usable.
- [ ] It plays one light haptic and no sound, and shows with Android notifications off.
- [ ] Text is cut at 2 lines and the name at 1, nothing overflows at text scale 2, and a screen reader announces it, can open it and can dismiss it.
- [ ] Tapping a message notification opens that Chat (warm and cold start, including an uncached conversation). Tapping a friend request or accepted notification opens the Friends tab.
- [ ] Opening a chat clears its notification.
- [ ] The lock-screen version of every notification hides names and text.
- [ ] On Android 13+, the explanation screen appears once on the first Chats visit after sign-in or signup, "Turn on" shows the system prompt, and "Not now" or a denial never asks again. Android 10-12 shows nothing.
- [ ] With notifications off, the app works normally and Settings shows "Notifications are off", which opens the system notification settings. The row disappears once they are enabled.
- [ ] The token is registered on login, on every start and on token refresh, even with notifications off, and a new registration replaces the previous token and any other user's row with the same token.
- [ ] A token reported invalid by FCM is deleted by the Edge Function.
- [ ] A failing push call never fails or delays the message or friend action that triggered it.
- [ ] The Messages and Friend requests channels exist and can be silenced independently.
- [ ] A push for a user who isn't the one logged in on the device is not shown.
- [ ] Edge Function tests cover the cases listed above, with a mocked FCM client.

### Decisions made while writing this feature
Recorded in `ALIGNMENT.md`: data-only payload with locally built notifications (Q62), 100-char push body (Q63), permission and token registration rules (Q64), two channels (Q65). Added later: in-app notification (Q83), stacked message notifications planned for v2 (Q85).

---

## 3.6 Feature: Read receipts

**Summary:** Each user has a per-conversation "read up to" pointer (a message sequence number). It drives the unread count on the Chats list and the "Seen" label the other person sees. Always on, no setting (Q25). No ticks and no delivered state; a sent but unread message has no indicator (Q23). (Q23-Q25, Q36, Q66, Q67)

### Screens and states
No new screens. Adds to existing ones:

| Where | State |
|---|---|
| **Chat** | "Seen" label under my newest read message (absent when none is read) |
| **Chats tab** | Unread count badge per row (server-derived, "99+" cap, hidden at 0) (3.3) |

### Flows and rules
- **When a message counts as read (Q24):** the Chat is on screen, the app is in the foreground, the user is scrolled to the newest message, and the device is online. A chat opens at the newest message, so opening it with unread messages marks them read at once.
- **Updating the pointer (Q66):** the client calls a server function with the conversation ID and the highest sequence number displayed at the bottom. The server keeps `greatest(old, new)`, caps it at the conversation's current maximum, and allows only participants (also after an unfriend). The pointer never moves backwards, so two devices can't undo each other (Q8).
- **Triggers:** the Chat is opened, the app resumes with the Chat open, connectivity returns with the Chat open, the user scrolls to the bottom, or a new message arrives while the Chat is at the bottom. Only calls that would raise the known pointer are sent. A failed call is dropped silently and happens again at the next trigger. Nothing is queued (Q19, Q24).
- **Read while offline (Q24):** not recorded. The next time that chat is open, online and at the bottom, the pointer is updated. "Seen" can appear late for the other person.
- **Scrolled up (Q57):** new messages arriving while the user is scrolled up stay unread until the bottom is reached (via the pill or scrolling).
- **Unread count (Q66):** per conversation, the number of messages from the other person with a sequence above my pointer, computed on the server. My own messages never count. The unread badge on the chat row updates live through Realtime, and the count drops after a successful pointer update.
- **"Seen" label (Q67):** shown once, with no time, under the newest message I sent whose sequence is at or below the other person's pointer. It moves down as the pointer advances. Pending and failed messages never show it. It stays visible after an unfriend. The Chats list shows no Seen indicator.
- **Sync:** the other person's pointer is cached in Drift and updated by Realtime in the foreground and by the catch-up fetch on resume and reconnect (Q36). The UI reads it from Drift only.
- **No opt-out (Q25):** both people always send and see receipts.

**Implementation constraints:**
- The pointer lives on the server (one value per user per conversation) and is not part of the outbox.
- RLS lets a user read only the pointers of conversations they are in. Writes go only through the server function.
- pgTAP tests (Q38): the pointer never decreases, a value above the maximum sequence is capped, non-participants are rejected, the unread count excludes own messages.

### Acceptance criteria
- [ ] Opening a chat with unread messages, online and in the foreground, sets my pointer to the newest message and clears the row's unread badge.
- [ ] While scrolled up, incoming messages stay unread and raise the chat row's unread badge. Reaching the bottom marks them read.
- [ ] Offline, or with the app in the background, nothing is marked read. It is marked the next time the chat is open, online and at the bottom.
- [ ] The pointer never moves backwards, even with an older sequence number or from two devices (pgTAP).
- [ ] A sequence number above the conversation's maximum is capped, and a non-participant is rejected (pgTAP).
- [ ] The unread count comes from the server and excludes my own messages (pgTAP).
- [ ] "Seen" appears under my newest message the other person has read, with no time, and moves down as they read more.
- [ ] Pending and failed messages never show "Seen".
- [ ] "Seen" stays visible after an unfriend, and the pointer update still works for a read-only chat.
- [ ] A failed pointer update causes no error UI and succeeds at a later trigger.
- [ ] The other person's pointer update reaches me live in the foreground, and after a catch-up fetch on resume and reconnect.
- [ ] There is no setting to turn receipts off.

### Decisions made while writing this feature
Recorded in `ALIGNMENT.md`: pointer mechanics and unread count (Q66), "Seen" label rules (Q67).

---

## 4. Cross-cutting rules

Rules that apply to every feature. Stories (Step 3) should reference this section instead of repeating it, and the agent review (Q39) checks them on every PR.

### 4.1 Platform and environments (Q2, Q3, Q4, Q42)
- Android 10 (API 29) and up, portrait use. QA runs on two API 34 Google Play emulators, and the automated milestone test on one, against local Supabase (Docker), reached at `10.0.2.2`.
- A local/hosted environment switch exists from the first ticket (build flavor or `--dart-define`), covering the Supabase URL and anon key. Local and hosted share one Firebase project. Secrets and the release signing key are never committed.
- The deploy milestone is part of v1: hosted Supabase project, SMTP for codes (Q6), signed release APK, then the real-phone checklist (Q4), including background push, before the friend is invited. The signing key is reused so updates install over the old version.
- The hosted project's `auth.email.otp_expiry` is verified at deploy (3.1).

### 4.2 Architecture constraints (Q31, Q36)
- Feature-first folders (`auth`, `friends`, `chat`, `push`), each split into data (Supabase and Drift repositories), bloc and ui. State management is flutter_bloc.
- The UI reads only from Drift streams. A sync layer writes server data into Drift. Screens never read directly from the network, except search and the one-shot actions that need a connection.
- All reading and writing of message bodies goes through one repository layer.
- Live updates use Realtime in the foreground. A catch-up fetch runs on resume and whenever Realtime reconnects, because subscriptions can drop silently.
- Server-enforced rules (friendship, validation, ordering, read pointer) live in the database via RLS and functions. The client's checks only serve UX.

### 4.3 Security and privacy (Q30, Q27, Q29)
- TLS everywhere, Row Level Security on every table, and no policy that lets a client list other users' data (profiles, requests, conversations, messages).
- Messages are plain text in Postgres in v1, and message text passes through FCM (truncated, Q63). End-to-end encryption is out of scope.
- `allowBackup=false`. The local database is unencrypted and relies on the app sandbox and the logout wipe (Q29).
- Logs, crash output and analytics (none are planned) never contain message text, passwords or codes (Q68).
- The Supabase service key and the FCM service account exist only in server-side secrets, never in the app.

### 4.4 Appearance (Q32-Q35)
- Dark theme only, whatever the system setting. Custom design, built to the exported screens and tokens in `design/`. UI tickets cite the specific PNGs.
- Every screen in this PRD has every listed state designed or covered by a shared pattern (offline, error, loading, empty).
- Avatars are initials only (no profile photos, Q43). Strings are English and hard-coded, with no localization (Q43).

### 4.5 States and errors (Q19, Q58, Q59, Q68)
- Each screen implements loading, empty, populated, offline and error states as listed in its feature section.
- Spinners appear only for a first load with an empty cache and for in-progress actions. Cached data is never hidden behind a spinner.
- Every error state offers "Try again". Field problems show inline. Raw exceptions and status codes are never shown.
- A network error counts as offline (Q59). Any other unexpected server error shows "Something went wrong. Try again."
- The "No connection" / "Reconnecting..." banner behavior is defined once in 3.4 and reused on Chats, Friends and Chat.

### 4.6 Session and lifecycle (Q8, Q21, Q29)
- A stored valid session opens the app without a network check (Account details if that account has no profile, Q73). Expired access tokens are refreshed when online. A rejected refresh goes to Login and keeps the outbox.
- Logout wipes the local database. Nothing else deletes local data (Q60).
- App open, resume and reconnect are the only sync moments. There is no background sending or syncing while the app is closed (Q20). The only background work is receiving a push (3.5).

### 4.7 Time and formatting (Q55)
- Server timestamps are stored in UTC and shown in device local time and in the device 12h/24h format. Day separators use the device's local day.

### 4.8 Testing and delivery (Q37-Q41)
- TDD is the working method: a failing test comes first. CI runs tests and an 80% line coverage gate on hand-written Dart, with generated files excluded.
- Every RLS policy and DB function has a pgTAP test, and the Edge Function has Deno tests (Q38).
- One branch and PR per ticket, tickets are GitHub Issues closed by their PR. A milestone run takes them one at a time: fresh agents implement and review, and the PR is merged automatically once the review approves it and CI is green (Q39-Q41).
- Anything that can't be checked on an emulator (killed-app push, OEM battery behavior, real network switching, API 29 and pre-13 permission paths) belongs on the real-phone checklist (Q3, Q4), not in a ticket's acceptance criteria.

### Acceptance criteria
- [ ] One switch selects local or hosted config, and no secrets or signing keys are in git.
- [ ] No feature screen reads from the network directly for data that is cached. Lists and chats render from Drift streams.
- [ ] Every table has RLS enabled, and a pgTAP test proves a client can't read others' data.
- [ ] The app renders dark only with the system set to light.
- [ ] Every network-backed screen has an error state with "Try again" and no raw error text.
- [ ] Logs contain no message text, passwords or codes.
- [ ] `allowBackup` is false in the manifest.
- [ ] CI fails below 80% line coverage on hand-written Dart.

### Decisions made while writing this section
Recorded in `ALIGNMENT.md`: error, loading and retry conventions (Q68). The rest restates earlier decisions (Q2-Q4, Q27, Q29-Q41, Q43, Q55, Q58-Q60).

---

## 5. Open questions (consolidated)

No open question blocks Step 2.5 (Design) or Step 3 (Stories). This section gathers what the feature sections leave to others. Prerequisites and accepted risks mirror `ALIGNMENT.md` (Open items), which wins on any conflict.

### 5.1 Prerequisites that need the user
| Needed | Before | Ref |
|---|---|---|
| Designs in `design/` (PNGs and `tokens.md`), covering every screen and state in section 3 | Step 3 | Q33, Q34 |
| GitHub repo (public, Q39) with `gh` access (the user runs `git init` and creates the repo) | Step 3 | Q39, Q41 |
| Firebase project (FCM) and the service account key | The push tickets | 3.5 |
| Hosted Supabase project, Gmail app password for SMTP, release signing key, a real phone | The deploy milestone | Q2, Q4, Q6, Q42 |

### 5.2 Decisions deferred to stories
Details the PRD deliberately leaves open, which the story or the implementing agent picks (state the choice in the PR). Conversation ID, read pointer storage, Edge Function invocation and the local/hosted switch were settled in Step 3 (Q69-Q72):
- Deterministic conversation ID scheme (e.g. UUIDv5 of the two sorted user IDs) (3.3, Q15).
- Local/hosted switch mechanism: flavors or `--dart-define` (4.1).
- Mechanism that invokes the Edge Function (database webhook, trigger with `pg_net`, or Realtime) and the shared-secret check (3.5).
- Schema and table names, including where the read pointer lives (conversation row columns or a separate table) (3.6, Q66).
- Page size details around the ~50 messages per page (3.3, Q22).
- Exact copy for error and offline messages, within the rules of 4.5.

### 5.3 Assumptions made during the PRD (flag in review if wrong)
- Re-requesting, accept and decline of a missing request show "Request no longer exists" (Q53, assumed).
- Portrait-only use, and real-phone-only checks stay on the real-phone checklist, not in ticket criteria (4.1, 4.8).
- A push for a user other than the one logged in on the device is dropped silently (3.5).
- A failed push is dropped, with no retry queue (3.5).
- Opening a chat always scrolls to the newest message, so opening marks unread messages read (3.6, Q66).

### 5.4 Accepted risks (from `ALIGNMENT.md`)
- First real-phone test is at the deploy milestone, so device-only push bugs surface late (Q4).
- Free hosted Supabase projects pause when inactive (Q2).
- Verification and reset codes may land in spam (Q6).
- Push goes only to the most recently opened device (Q8).
- A force-stopped app receives no push (Q62).
- A declined person can re-send friend requests repeatedly (Q13).
- An abandoned unfinished signup leaves an account with no profile, which is never cleaned up (Q73).
- A password reset doesn't sign out other sessions, and abandoning it midway leaves the user signed in (Q7).
- After an offline "Log out anyway", message previews can keep arriving on the logged-out device (Q29).
- Signup with an already-registered email reveals that the email has an account (Q44).
- Message text is plain in Postgres and passes through FCM until E2E in v2 (Q27, Q30).
- Bugs found during the week of real use are follow-up work, not part of v1 done (Q1).

### 5.5 Next step
Step 2 (PRD) is complete. Step 2.5 (Design: local mockups in `design/`, Q33) comes next and uses the screen and state tables in section 3 as the canonical list. Step 3 (Stories) starts only after the designs exist.
