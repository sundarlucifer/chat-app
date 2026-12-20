# Alignment

Output of workflow step 1 (Align). Foundation for the PRD and tickets.

Status: **complete** (2026-12-17), scope-reviewed and trimmed 2026-12-20. Each entry states the current decision; there are no later amendments to read around.

## Already decided (from CLAUDE.md)
- 1:1 chat app in Flutter, Android first
- Learning project for agentic development: built properly (tests, reviews, git), not for publishing
- State management: flutter_bloc
- Backend: Supabase (local via Docker)
- Auth: email/password; users find each other by username
- Local DB: Drift (SQLite), for offline support
- Push: Firebase Cloud Messaging, triggered by a Supabase Edge Function
- v1 scope: 1:1 text messaging, offline support, push notifications, read receipts

## Topics to cover
- [x] Goals and definition of done
- [x] Dev and QA setup (devices, reaching local Supabase)
- [x] Accounts and auth
- [x] Usernames, profiles, user discovery
- [x] Starting a conversation, spam/blocking
- [x] Conversation list
- [x] Messaging behavior (limits, edit/delete, ordering)
- [x] Offline support and sync
- [x] Read receipts
- [x] Push notifications
- [x] Security and privacy
- [x] UI/UX
- [x] Architecture and code conventions
- [x] Testing, reviews, git
- [x] Explicitly out of scope

## Decisions

### Q1. Definition of done for v1
**Decision:** Daily-usable. The user could really chat with a friend on it for a week: all v1 features plus error, empty and loading states. v1 counts as done at the deploy milestone: hosted deploy, the real-phone checklist (Q4) and the friend able to install. The week of real use is the feedback period after; bugs found then become follow-up tickets.
**Considered:** feature demo (skips edge cases), production-grade (too large, not publishing), workflow first (app may end up rough).

### Q2. Dev and QA environment
**Decision:** Develop and QA against local Supabase (Docker). A final milestone deploys to a free hosted Supabase project for the week of real use. This milestone is part of v1, not optional.
**Implications:** environment config (local/hosted) from the start; a deploy milestone in the tickets; free projects pause when inactive.
**Considered:** local + Tailscale (machine on all week), same Wi-Fi only (push/mobile data untested), cloud from day one (contradicts stack), making the deploy a separate optional release.

### Q3. QA devices
**Decision:** Two emulators during development and QA. Minimum supported Android is 10 (API 29). Both emulators run API 34 (Google Play images) and reach local Supabase at 10.0.2.2 through a local/hosted environment switch.
**Implications:** push testing needs Google Play system images; OEM battery optimizations and real network switching won't be exercised; neither will the API 29 minimum or the pre-Android-13 path without a notification permission.
**Considered:** phone + emulator, two physical phones.

### Q4. First real-phone test
**Decision:** At the deploy milestone: a real-phone checklist (including background push) after moving to hosted Supabase and before inviting the friend. Using the app on a real phone is mandatory for v1 to count as done.
**Accepted risk:** device-only push problems surface late and may force rework.
**Considered:** smoke test right after push tickets, no planned device test.

### Q5. Email verification
**Decision:** Required, via a 6-digit code typed into the app.
**Implications:** code-entry screen with resend/wrong/expired states; local dev reads codes from the Supabase local mail catcher; hosted use needs an SMTP provider.
**Considered:** no verification, magic link (needs deep links).

### Q6. SMTP for hosted environment
**Decision:** Gmail with an app password, ideally from a new throwaway account. Set up in the deploy milestone.
**Implications:** needs 2FA on that account; codes may land in spam; credentials stay out of git.
**Considered:** Brevo free tier, Resend + own domain, deciding at deploy.

### Q7. Forgotten password
**Decision:** In-app "Forgot password": emailed 6-digit code, then set a new password. No change-password screen while logged in. A reset leaves other sessions signed in (Q8). The code flow gives a session before the new password is set, so abandoning midway leaves the user signed in; accepted. Password minimum is 8 characters.
**Considered:** manual reset from dashboard, reset + change in settings.

### Q8. Devices per account
**Decision:** Several devices may be logged in at once, using normal Supabase sessions. There is one push token per user, and the last app start wins: on login, on every app start and on FCM token refresh, a logged-in online app registers its token and replaces the previous one, so push goes to the device that was opened most recently. Logging out removes the push token only if it is the one currently registered, so an older device logging out never removes a newer device's token. An FCM token is unique across all users: registering it deletes any other user's row holding the same token, so a device only ever receives push for the account that registered last.
**Implications:** no forced sign-out and no server-side revocation of access tokens. The read pointer only moves forward, so two devices cannot move it backwards.
**Accepted risk:** only the most recently opened device gets push; the others keep working but get none until they are opened. Opening an old device takes push back from the one in use. v1 is built for one phone per person.
**Considered:** one device at a time with the old device signed out on new login (needs token revocation, a "signed out" screen and discarding the old device's unsent messages).

### Q9. Profile contents
**Decision:** Unique, permanent @username (3-20 chars, a-z 0-9 _) for finding people, plus an editable display name shown in chats. Initials as avatar, no photos. The username is chosen on the signup form, together with email, password and display name. Username input is lowercased automatically. Display name is 1-30 characters, trimmed. The username is reserved from signup, but an unverified account is invisible (not searchable, cannot receive friend requests), and signing up again with the same email replaces the old unverified profile (new username allowed, new code sent). Unverified signups are never otherwise cleaned up.
**Settings screen:** display name (editable), @username and email (read-only), a "Notifications are off" row when permission is denied (opens system settings), log out, and the app version.
**Considered:** username only, changeable username, profile photo.

### Q10. User discovery
**Decision:** Exact username search, case-insensitive. Returns that user or "No user found"; unverified accounts are never returned. No browsing or prefix search. Searching your own username shows "That's you"; searching a friend shows them as "Already friends"; a user with a pending request shows its state.
**Implications:** database access rules must not let clients list all profiles; searching needs a connection.
**Considered:** prefix search, exact + share link/QR.

### Q11. Permission to message
**Decision:** Friend requests. Two users must be connected before either can send messages.
**Implications:** friendship must be enforced server-side on message inserts.
**Considered:** direct messaging with or without block, message requests.

### Q12. Friend request scope
**Decision:** Send, cancel, accept, decline (no push to the sender), and unfriend. Unfriending stops messaging both ways but keeps history. No blocking in v1.
**Considered:** accept/decline only, adding blocking.

### Q13. Re-requesting
**Decision:** Declining deletes the request; the sender gets no push, and the request just disappears from their outgoing list. Anyone can send a new request to anyone they are not friends with, at any time, including after a decline, a cancel or an unfriend. Every request that is created sends a push to the recipient.
**Implications:** a request is either pending or gone; no hidden "declined" state and no "already pushed" tracking. Cancelling a request that is already gone shows "Request no longer exists" and refreshes the list. The server allows only one pending request per sender-recipient pair.
**Accepted risk:** a declined person can re-send repeatedly. v1 has no blocking and few known users; cooldowns, silent declines and blocking are v2 candidates.
**Considered:** keeping a declined request looking pending to the sender, one push per sender-recipient pair, cooldowns, rate limiting, removing cancel.

### Q14. Crossing friend requests
**Decision:** If A sends a request to B while B has a pending request to A, they become friends at once. B gets the "accepted" push.
**Implications:** must be atomic server-side, so two simultaneous sends produce one friendship.
**Considered:** prompting to accept the existing request, two independent requests.

### Q15. Home screen
**Decision:** Two bottom tabs. **Chats**: conversations that have messages, newest first, with unread count. A conversation is created when the first message is sent; its ID is derived from the two sorted user IDs, sent with the first message and upserted by the server, so simultaneous first messages cannot create duplicates; unread counts come from the server; a chat stays listed, read-only, after an unfriend (Q12). A fresh device downloads the conversations that have messages. **Friends**: three sections: Incoming requests (with badge), Outgoing requests (display name, @username, "Pending", Cancel button) and Friends; add by username. Unfriend is in the chat screen's app bar menu and on long-press of a friend row, both with a confirmation dialog. Settings behind an icon.
**Considered:** single friends-as-chats list, three tabs.

### Q16. Actions on sent messages
**Decision:** Sent messages are immutable. Long-press to copy text. No edit or delete for everyone. The only removal is discarding an unsent (pending or failed) message from your own device (Q20, Q21).
**Implications:** message sync is append-only; the server never sees an edit or delete.
**Considered:** delete for everyone, edit + delete for everyone.

### Q17. Message content
**Decision:** Plain text up to 4,000 characters, enforced on client and server. Leading and trailing whitespace is trimmed before sending. Emoji and line breaks allowed, whitespace-only rejected, URLs tappable and open in the browser.
**Considered:** plain text without links, Markdown.

### Q18. Message ordering
**Decision:** Ordered by a per-conversation sequence number assigned by the server, identical on both phones. The server assigns it by incrementing a counter on the conversation row inside the insert, which locks that row, so sequence order equals commit order and a lower number never commits after a higher one is visible. A plain global sequence is not enough, because its numbers can commit out of order. The server receive time is stored and is the displayed time. Unsent messages sit at the bottom until sent, in the order they were written; the outbox sends them one at a time per chat, oldest first, so they get consecutive numbers in that order.
**Considered:** ordering by client clock, server order with both times shown.

### Q19. Offline scope
**Decision:** Cached chats and friends are readable offline. Messages are the only queued write, sent on reconnect. Friend actions, user search and profile edits need a connection and show an offline state.
**Implications:** outbox in Drift; client-generated message IDs so retries don't create duplicates.
**Considered:** read only, queueing everything (including read pointer updates).

### Q20. When queued messages are sent
**Decision:** On app open/resume, and on reconnect while the app is running. No background sending. A message that can't be sent for any reason other than the permanent rejections in Q21 stays pending and is retried at those moments; it never becomes failed. Any unsent message can be discarded by long-press.
**Considered:** WorkManager background send, reminder notification.

### Q21. Messages rejected because of an unfriend
**Decision:** The message shows as failed with a discard option (local only) and is not retried. The composer is replaced by "You can't message this person" as soon as the cached friendship is gone, not only after a rejected send. The app never states that they were unfriended. If they become friends again, failed messages stay failed (discardable, never auto-retried) and the composer returns.
**Permanent failures (allowlist):** only a server rejection because the users are not friends, or a validation rejection (empty, over 4,000 characters). Everything else is retried at the Q20 moments: network errors, timeouts, 5xx, and unknown errors. An expired session is refreshed and retried; if the refresh is rejected, the app goes to login and keeps the outbox.
**Implications:** the outbox must tell permanent rejections apart from retryable errors, using the allowlist above.
**Considered:** explicit "removed you as a friend" notice, fake success.

### Q22. History on a fresh device
**Decision:** Download the latest ~50 messages per chat; older pages load on scroll-up and are then cached. The server keeps all messages. After being offline, a device fetches messages with a sequence number above its newest cached one (paged), so there are no gaps (Q18).
**Considered:** full history download, delete from server after delivery.

### Q23. Outgoing message states
**Decision:** Pending and failed indicators on messages, plus a single "Seen" label under the last message the other person has read (Instagram-style). No ticks, no delivered state. A sent but unread message has no indicator.
**Implications:** a per-user, per-conversation "read up to" pointer is enough, stored as a message sequence number (Q18); no per-message receipts.
**Considered:** pending/sent/read ticks, adding delivered.

### Q24. When a message counts as read
**Decision:** When the chat is on screen, the app is in the foreground and the user is scrolled to the newest message, and the device is online. The read pointer is only updated while online and only moves forward. Messages read while offline are caught up the next time that chat is open, online, and meets the same conditions.
**Implications:** the outbox contains messages only; "Seen" can appear late for the other person.
**Considered:** any chat open marks all read, queueing offline reads and syncing on reconnect.

### Q25. Read receipt opt-out
**Decision:** Always on, no setting.
**Considered:** reciprocal toggle, one-way toggle.

### Q26. Events that push
**Decision:** New message, friend request received, friend request accepted. Never for declines or unfriends. The Android 13+ notification permission is asked once, behind a short explanation screen, the first time the user reaches the Chats tab after signing in or verifying their email. If denied, the app works normally and Settings shows a "Notifications are off" row.
**Considered:** messages only, messages + incoming requests.

### Q27. Message notification content
**Decision:** Display name + message text (e.g. "Alex: are we still on for 7?"), hidden on the lock screen when Android hides sensitive content. Accepted that message text passes through FCM. Friend request pushes read "Alex sent you a friend request" and "Alex accepted your friend request".
**Considered:** name only, ID-only push with on-device fetch.

### Q28. Notification behavior
**Decision:** One notification per chat, replaced by the newest message. Friend request pushes are one notification per request, never replaced. No push of any kind is shown while the app is in the foreground, including for other chats; the Friends badge and Chats unread counts update live instead. Tapping a message push opens that chat; tapping a friend request or accepted push opens the Friends tab.
**Implications:** FCM notification tag per conversation; opening a chat should clear its notification.
**Considered:** one per message, stacked conversation style.

### Q29. Logging out
**Decision:** Normally requires a connection, so the push token is actually removed (subject to Q8). If offline or the request fails, a "Log out anyway" option wipes the local data and signs out locally, possibly leaving a stale push token. If there are unsent messages, confirm first ("2 messages won't be sent"). Then wipe the local database.
**Implications:** the Edge Function must delete push tokens that FCM reports as invalid. After "Log out anyway" the stale token keeps delivering previews to the logged-out device until that user registers a token on another device or someone else logs in on that device (which takes the token over, Q8); accepted.
**Considered:** allowing offline logout, keeping data for re-login.

### Q30. Server-side privacy
**Decision:** v1 uses TLS + Row Level Security; messages are plain text in Postgres. End-to-end encryption is planned for v2 or later. Android auto-backup is disabled (allowBackup=false); the local database is not encrypted, relying on the app sandbox and the logout wipe.
**Implications:** E2E will later conflict with Q22 (history on a fresh device needs keys), Q27 (message text in push), and will need a plan for existing plaintext messages.
**Considered:** server-side encryption at rest, E2E in v1.

### Q31. Preparing for E2E
**Decision:** No preparatory features or schema. Only constraint: all reading and writing of message bodies goes through one repository layer. The clashes with Q22/Q27 and the plaintext migration are solved in v2.
**Considered:** adding encryption columns now, switching to name-only push now.

### Q32. Look and feel
**Decision:** Custom design, with mockups made before building to them.
**Implications:** a design phase is needed; UI tickets need a visual reference; visual QA is harder for an AFK agent.
**Considered:** stock Material 3 with light + dark, Material 3 light only.

### Q33. Who makes the mockups, and when
**Decision:** The user designs them in Figma and brings them after the PRD, before stories (step 3) are written.
**Implications:** step 3 is blocked until designs exist; the PRD should include a screen and state inventory to design from.
**Considered:** agent-made HTML mockups, a design ticket in step 4, no mockups.

### Q34. Design handoff
**Decision:** Each screen exported as a PNG into `design/` in the repo, plus a short md with colors, fonts and spacing. UI tickets reference these files.
**Considered:** Figma MCP server, both.

### Q35. Theme
**Decision:** Dark only, regardless of the system setting.
**Considered:** light + dark via tokens, light only, both fully designed.

### Q36. Code structure
**Decision:** Feature-first folders (auth, friends, chat, push), each with data (Supabase + Drift repositories), bloc and ui layers. UI reads from Drift streams; sync writes into Drift. Live updates use Supabase Realtime while the app is in the foreground; on resume and reconnect the app runs a catch-up fetch (Q22), because subscriptions can drop silently.
**Considered:** full Clean Architecture, layer-first.

### Q37. Testing bar
**Decision:** TDD (failing test first) is the working method; an 80% coverage gate in CI (Q38) is the floor, and the agent review (Q39) checks that tests came with the change.
**Considered:** layered tests without a coverage target, layered + E2E tests, unit tests only.

### Q38. Coverage gate definition
**Decision:** 80% line coverage on hand-written Dart (generated files excluded), plus required tests for every RLS policy and DB function (pgTAP) and for the Edge Function (Deno).
**Considered:** gating logic layers only, Dart coverage without backend tests.

### Q39. Git and review flow
**Decision:** Private GitHub repo. One branch and PR per ticket; CI runs tests and the coverage gate; an advisory agent code review, started by the user in a separate fresh session, with findings as PR comments; the user decides and merges.
**Implications:** the user does git init and creates the private repo (with `gh` access) before step 3, since tickets are GitHub Issues (Q41). CI and the coverage gate belong in the first tickets.
**Considered:** auto-merge, local branches only, committing to main.

### Q40. Agent autonomy during implementation
**Decision:** One ticket per session. The agent does one ticket, opens the PR and stops; the user merges and starts the next.
**Implications:** each ticket must be self-contained enough for a fresh session to pick up.
**Considered:** working only unblocked tickets, stacked PRs.

### Q41. Where tickets live
**Decision:** GitHub Issues, one per ticket, closed by its PR.
**Implications:** the GitHub repo and `gh` must be set up before step 3.
**Considered:** markdown files in the repo, a single TODO.md.

### Q42. Distribution for the real-use week
**Decision:** Signed release APK, sent to the friend directly or via Drive (the repo is private). Updates are installed by hand.
**Implications:** signing key kept out of git and reused so updates install over the old version.
**Considered:** Firebase App Distribution, Play internal testing.

### Q43. Out of scope for v1
**Decision:** Out: group chats, media/voice messages, calls, typing indicators, online/last seen, reactions, replies to a message, in-chat search, muting, blocking, account deletion, profile photos, iOS/web, localization.
**Considered:** pulling in typing indicators, replies, or account deletion.

## Open items
Nothing blocks the PRD.

### Prerequisites that need the user
- Private GitHub repo and `gh` access, before step 3 (Q41)
- Figma designs exported to `design/`, after the PRD and before step 3 (Q33, Q34)
- Firebase project, before the push tickets
- Hosted Supabase project, Gmail app password, signing key and a real phone, for the deploy milestone (Q2, Q4, Q6, Q42)

### Accepted risks
- First real-phone test is at the deploy milestone, so device-only push bugs surface late (Q4)
- Free hosted Supabase projects pause when inactive (Q2)
- Verification and reset codes may land in spam (Q6)
- Push goes only to the most recently opened device; opening another device takes it over (Q8)
- A declined person can re-send friend requests repeatedly (Q13)
- An abandoned unverified signup keeps its username until the same email signs up again (Q9)
- A password reset does not sign out other sessions, and abandoning the reset midway leaves the user signed in (Q7)
- After an offline "Log out anyway", message previews can keep arriving on the logged-out device (Q29)
- Bugs found during the week of real use are follow-up work, not part of v1 done (Q1)
