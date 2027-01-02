# Alignment

Output of workflow step 1 (Align). Foundation for the PRD and tickets.

Status: **complete** (2026-12-17), scope-reviewed and trimmed 2026-12-20. Q44 onward were added during the PRD step (2026-12-20). Each entry states the current decision, except where an entry ends with a "Superseded" note naming the later entry that replaces part of it (Q73 onward were added after Stories, 2026-12-25).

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
**Decision:** Two emulators for the user's QA. The automated test at the end of a milestone run uses one, with the second user scripted through the API, because of the machine's memory. Minimum supported Android is 10 (API 29). The emulators run API 34 (Google Play images) and reach local Supabase at 10.0.2.2 through a local/hosted environment switch.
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
**Decision:** In-app "Forgot password": emailed 6-digit code, then set a new password. No change-password screen while logged in. A reset leaves other sessions signed in (Q8; see Q77 for how). The code flow gives a session before the new password is set, so abandoning midway leaves the user signed in; accepted. Password minimum is 8 characters.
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
**Superseded in part by Q73 (2026-12-25):** the signup form, the reservation of the username at signup, and the replacement of unverified profiles. The username format, display-name rule, permanence and Settings screen still apply.
**Extended by Q81 (2026-12-30):** the chat app bar shows the @username under the display name.

### Q10. User discovery
**Decision:** Exact username search, case-insensitive. Returns that user or "No user found"; unverified accounts are never returned. No browsing or prefix search. Searching your own username shows "That's you"; searching a friend shows them as "Already friends"; a user with a pending request shows its state.
**Implications:** database access rules must not let clients list all profiles; searching needs a connection.
**Considered:** prefix search, exact + share link/QR.
**Superseded in part by Q73 (2026-12-25):** the accounts excluded from search are those without a profile, verified or not. The other search rules still apply.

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
**Superseded in part by Q73 (2026-12-25):** the first Chats visit that triggers the permission ask is the one after signing in or finishing signup, not after verifying the email. The push events and the rest of the ask still apply.

### Q27. Message notification content
**Decision:** Display name + message text (e.g. "Alex: are we still on for 7?"), hidden on the lock screen when Android hides sensitive content. Accepted that message text passes through FCM. Friend request pushes read "Alex sent you a friend request" and "Alex accepted your friend request".
**Considered:** name only, ID-only push with on-device fetch.

### Q28. Notification behavior
**Decision:** One notification per chat, replaced by the newest message. Friend request pushes are one notification per request, never replaced. No push of any kind is shown while the app is in the foreground, including for other chats; the Friends badge and Chats unread counts update live instead. Tapping a message push opens that chat; tapping a friend request or accepted push opens the Friends tab.
**Implications:** FCM notification tag per conversation; opening a chat should clear its notification.
**Considered:** one per message, stacked conversation style.
**Superseded in part by Q83 (2027-01-02):** a push that arrives in the foreground can show an in-app notification. It still never shows an Android notification in the foreground, and the other rules still apply.
**v2:** stacked message notifications (Q85).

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
**Decision:** The agent designs them as local HTML mockups (`design/mockups.html`, rendered to PNG by `design/render.sh`) and the user reviews them, after the PRD and before stories (step 3) are written.
**Implications:** step 3 is blocked until designs exist; the PRD's screen and state inventory is what gets designed. `design/mockups.html` is the editable source: change it and re-render rather than editing PNGs.
**Considered:** the user designing in Figma (tried: subscription limits on both the Figma agent and Figma MCP, and the generated design system was disliked), a design ticket in step 4, no mockups.

### Q34. Design handoff
**Decision:** Each screen state is committed as a PNG in `design/png/` (`<screen>_<state>.png`, 360x800 dp at 2x), plus `design/tokens.md` with colors, fonts and spacing. UI tickets reference these files.
**Considered:** Figma exports, Figma MCP server (Q33).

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
**Decision:** Public GitHub repo (changed from private during step 3). One branch and PR per ticket; CI runs tests and the coverage gate; an agent reviews the code in a fresh session, with findings and a fixed verdict line as a PR comment. In a milestone run, a PR is squash-merged automatically by `tool/merge_pr.dart` once the latest review from the user's account approves its head commit and the required `flutter` and `database` checks are green. The user merges PRs made outside a run and PRs that change the merge gate itself (`_gateFiles` in the script: the script, CI, the review rules and the agent setup).
**Implications:** the user does git init and creates the repo (with `gh` access) before step 3, since tickets are GitHub Issues (Q41). Code, docs and issues are publicly readable, so secrets, keys and Firebase config files stay out of git. CI and the coverage gate belong in the first tickets. Agents post from the user's account, so the verdict shows that a review happened, not that the user did it.
**Considered:** a private repo, the user merging every PR, local branches only, committing to main.

### Q40. Agent autonomy during implementation
**Decision:** The user starts a milestone run; it takes the milestone's tickets one at a time, each implemented and reviewed by fresh agents and merged before the next is branched from `main`. A major design choice the spec leaves open is made by a decision agent, recorded on the ticket as unapproved, and listed for the user in the milestone's follow-up issue. A choice that contradicts this file, needs secrets, accounts or money, or destroys data waits for the user. The run ends with the follow-up issue and an emulator test of `main`.
**Implications:** each ticket must be self-contained enough for a fresh session to pick up. A rejected decision is changed in a later ticket, which is cheap for the schema only until the hosted deploy (Q2).
**Considered:** the user merging and starting every ticket, stacked PRs, skipping tickets with open decisions.

### Q41. Where tickets live
**Decision:** GitHub Issues, one per ticket, closed by its PR.
**Implications:** the GitHub repo and `gh` must be set up before step 3.
**Considered:** markdown files in the repo, a single TODO.md.

### Q42. Distribution for the real-use week
**Decision:** Signed release APK, sent to the friend directly or via Drive (the APK is not published in the repo). Updates are installed by hand.
**Implications:** signing key kept out of git and reused so updates install over the old version.
**Considered:** Firebase App Distribution, Play internal testing.

### Q43. Out of scope for v1
**Decision:** Out: group chats, media/voice messages, calls, typing indicators, online/last seen, reactions, replies to a message, in-chat search, muting, blocking, account deletion, profile photos, iOS/web, localization. Web is enabled for development only (Q78).
**Considered:** pulling in typing indicators, replies, or account deletion.

### Q44. Signup with an already-registered email
**Decision:** If the email belongs to a verified account, signup shows an explicit "already registered" error with a route to Login. An unverified account with that email is replaced, as in Q9.
**Implications:** the signup call must distinguish verified from unverified accounts and report it to the client; anyone can probe which emails have accounts.
**Accepted risk:** account enumeration through the signup form. Acceptable for a private learning app with few known users.
**Considered:** a generic "couldn't sign up" error (hides registered emails, but gives a forgetful user no direction).
**Superseded in part by Q73 and Q74 (2026-12-25):** no unverified account is replaced, and "registered" means a finished account. The explicit error and the accepted risk still apply.

### Q45. Resending codes
**Decision:** Resending a verification or reset code has a 60-second cooldown with a visible countdown on the button. There is no maximum number of resends. The cooldown is enforced on the client; the backend's own rate limits are the only server-side protection.
**Implications:** a countdown state on the Verify email and Reset code screens; the free Gmail SMTP quota (Q6) is protected only softly.
**Considered:** no limit, cooldown plus a maximum count (more states and a lockout recovery path).

### Q46. Code validity
**Decision:** Verification and reset codes (Q5, Q7) are valid for 1 hour (3600 s). The backend setting is pinned explicitly in project config for local and hosted, and verified in both: the docs disagree on the default (1 hour vs 24 hours) and the value has been reported to reset after migrations. An expired code shows its own error, separate from a wrong code.
**Implications:** the deploy checklist (Q4) includes confirming the expiry on the hosted project. The same setting also governs other email links, which v1 does not use.
**Considered:** the backend default (unclear what it is), 10 minutes (too short when codes may land in spam, Q6).

### Q47. Login with an unverified account
**Decision:** Logging in with an unverified account goes to the Verify email screen and sends a fresh code automatically, subject to the Q45 cooldown.
**Implications:** each such login attempt sends an email.
**Considered:** sending only when the user taps Resend (fewer emails, but a user waiting for a code that never comes).
**Superseded by Q73 (2026-12-25):** the app no longer creates unverified accounts that can log in, so there is no unverified-login state.

### Q48. Display-name validation in Settings
**Decision:** Editing the display name in Settings validates inline with the same rules as signup (1-30 characters, trimmed, Q9). Assumed during the PRD, not discussed.
**Considered:** errors only as a snackbar on save.

### Q49. Empty sections on the Friends tab
**Decision:** Incoming requests and Outgoing requests are hidden when empty. The Friends section is always shown; when empty it shows an empty state with an "Add friend" action.
**Implications:** the designs need a no-requests variant; the incoming badge (Q15) is the only signal for new requests while the section is hidden.
**Considered:** always showing all three sections with placeholder text.

### Q50. Ordering on the Friends tab
**Decision:** Friends are sorted case-insensitively by display name (A-Z). Incoming and Outgoing requests are sorted newest first.
**Implications:** a friend renaming themselves (Q9) can move their row after the next sync.
**Considered:** everything newest first.

### Q51. Username search input
**Decision:** The search field strips a leading "@" and lowercases the input. Input that doesn't match the username format (Q9: 3-20 chars of a-z 0-9 _) shows an inline format error and makes no network call. Valid input is searched exactly (Q10).
**Considered:** always searching and showing "No user found" for invalid input.

### Q52. Search result for a user with an incoming request
**Decision:** If the searched user already has a pending request to you, the result shows Accept and Decline, the same actions and behavior as in the Incoming list.
**Implications:** accept and decline are reachable from two screens and must share one implementation.
**Considered:** pointing to the Incoming list, showing "Send request" and relying on the crossing rule (Q14).

### Q53. Acting on a request that no longer exists
**Decision:** Accepting or declining a request that is already gone (cancelled by the sender in the meantime) shows "Request no longer exists" and refreshes the lists, the same as cancelling a missing request in Q13. Assumed during the PRD, not discussed.
**Considered:** a silent refresh.

### Q54. Chats list preview with unsent messages
**Decision:** The row preview and time come from the newest local message, including your own pending or failed one. Pending shows a clock icon and failed a red "!" before the text; the row time is the local creation time until the server time is known. A chat whose only messages are unsent is listed (it exists locally from the first send, Q15).
**Considered:** showing the last server message only, with "Sending…" for unsent-only chats.

### Q55. Message timestamps
**Decision:** Centered day separators (Today, Yesterday, weekday within the last 7 days, otherwise a date) in device local time. Each bubble shows its server receive time (Q18) as HH:mm following the device 12h/24h setting. Pending messages show the clock icon instead of a time.
**Considered:** day separators with time only on tap.

### Q56. Composer limits
**Decision:** The input is hard-capped at 4,000 characters (Q17), with a counter shown from 3,800. It is multiline, grows to about 6 lines and then scrolls. Send is disabled while the trimmed text is empty. The Enter key inserts a newline; only the Send button sends.
**Considered:** soft limit with an error beyond 4,000.

### Q57. New messages while scrolled up
**Decision:** If the user has scrolled away from the newest message, an incoming message does not move the list; a floating "New messages" pill with a count jumps to the bottom. The list auto-scrolls only when already at the bottom or after the user sends a message. Messages are not marked read until the bottom is reached (Q24).
**Considered:** always jumping to the newest message.

### Q58. Offline indicator
**Decision:** A slim "No connection" banner under the app bar on Chats, Friends and Chat while offline. When connectivity returns it briefly shows "Reconnecting…" until the catch-up fetch (Q22, Q36) completes, then disappears. Actions that need a connection also show their own offline state (Q19).
**Considered:** no global indicator.

### Q59. Offline detection
**Decision:** The app is offline when the OS reports no network, or when a request or the Realtime connection fails with a network error. Any successful request clears it. The OS signal alone isn't trusted as proof of being online, since captive portals and dead Wi-Fi look connected.
**Considered:** OS connectivity only.

### Q60. Local limits
**Decision:** No cap on the outbox or the local message cache in v1. Unsent messages queue indefinitely; cached data stays until the logout wipe (Q29).
**Considered:** capping unsent messages per chat.

### Q61. Send with unknown result
**Decision:** A send whose response was lost stays pending and is retried with the same client message ID; the server returns the existing row instead of inserting a duplicate (Q19). No special pre-check fetch.
**Considered:** catch-up fetch before each retry.

### Q62. Push payload type
**Decision:** The Edge Function sends high-priority, data-only FCM messages. The app builds every notification locally (flutter_local_notifications) in a background handler: per-chat tag (Q28), a private lock-screen version without the message text (Q27), and a tap payload. In the foreground the data message is ignored (Q28).
**Implications:** a force-stopped app receives nothing (Android behavior, accepted). Needs a background entry point that runs without the UI. The local notification doubles as the thing "open chat clears its notification" cancels (Q28).
**Considered:** FCM notification messages (no custom lock-screen version, less control over replace and clear).
**Superseded in part by Q83 (2027-01-02):** a data message received in the foreground is no longer ignored: it can show an in-app notification. It still never becomes an Android notification there.

### Q63. Push body length
**Decision:** The Edge Function truncates the message text in the push to 100 characters and appends an ellipsis when cut. The full text is read in the chat.
**Implications:** keeps the payload far under the 4 KB FCM limit and reduces the text that passes through FCM (Q27).
**Considered:** 300 characters, no truncation with a "New message" fallback.

### Q64. Notification permission and token registration
**Decision:** The push token is registered whenever a logged-in app is online (Q8), whether or not notifications are allowed, so pushes start working as soon as the user enables them in system settings. The explanation screen is shown once (Q26): "Not now" or a denied system prompt both count as the one ask. The Settings "Notifications are off" row shows whenever notifications are disabled for the app (any Android version) and opens the app's system notification settings. Before Android 13 there is no permission prompt, and the explanation screen is skipped.
**Considered:** registering only when permitted.

### Q65. Notification channels
**Decision:** Two Android channels: "Messages" and "Friend requests" (covering received and accepted pushes). Both created at first launch.
**Considered:** one channel.

### Q66. Read pointer mechanics
**Decision:** The pointer is one `last_read_seq` per user per conversation, updated through a server function that takes the conversation ID and a sequence number, applies `greatest(old, new)`, and caps the value at the conversation's current maximum sequence. Only participants can call it, and it works after an unfriend (reading history is still reading). The client sends the highest sequence number it has displayed at the bottom (Q24); a chat always opens scrolled to the newest message, so opening it with unread messages marks them read. A failed update is dropped silently and happens again at the next trigger. Unread count per conversation = messages from the other person with a sequence above the user's pointer, computed on the server. The other person's pointer reaches this device through Realtime and the catch-up fetch.
**Considered:** per-message receipts (Q23), client-side unread counts.

### Q67. "Seen" label rules
**Decision:** One "Seen" label (no time), under the newest message I sent whose sequence is at or below the other person's pointer. Pending and failed messages never get it. It moves down as the pointer advances, and stays visible after an unfriend. No Seen indicator anywhere else, including the Chats list.
**Considered:** showing a seen time, a Chats-list indicator.

### Q68. Generic error, loading and retry conventions
**Decision:** (a) Every network-backed screen has an error state with a "Try again" action; field-level problems show inline, everything else shows a screen-level message or snackbar. Messages are plain language and never show raw exceptions, status codes or stack traces. (b) Cached data is never replaced by a spinner (Q19); a spinner shows only for a first load with an empty cache and for in-progress actions (button or row level). (c) A failure that is a network error is treated as offline (Q59); any other server error shows the generic "Something went wrong. Try again." unless the feature defines a specific message. (d) Logs and crash output never contain message text, passwords or codes.
**Considered:** per-feature ad hoc handling.

### Q69. Conversation ID scheme
**Decision:** UUIDv5 of the two sorted user IDs (Q15). The namespace UUID is a fixed constant.
**Considered:** other deterministic schemes.

### Q70. Read pointer storage
**Decision:** A separate table with one row per user per conversation, holding `last_read_seq` (Q66).
**Considered:** columns on the conversation row.

### Q71. Edge Function invocation
**Decision:** A database trigger calls the Edge Function with `pg_net` and a shared secret (Q62). The call never blocks or fails the originating insert.
**Considered:** database webhook configured in the dashboard, Realtime.

### Q72. Local/hosted switch
**Decision:** `--dart-define-from-file`, without build flavors (Q2).
**Considered:** build flavors.

### Q73. Signup verifies the email first
**Decision:** Signup is three steps: (1) email, (2) 6-digit code, (3) password, display name and @username. The profile is created only at the final submit of step 3, which is also when the username is reserved. Nothing is replaced on a repeated signup. An account that stopped before step 3 finished is "unfinished": it has no profile, so nobody can see it, search for it or send it a request. Entering the same email again and verifying a new code, or reopening the app with the stored session, resumes at step 3. Step 3 offers "Use a different email", which signs out locally. There is no unverified-login state. Supersedes the parts of Q9, Q44 and Q47 noted on those entries.
**Implications:** steps 1 and 2 use Supabase `signInWithOtp` and `verifyOtp` (type `email`); the server emails the confirmation template to a new address and the magic link template to a verified one, so both must contain the code. Step 3 sets the password with `updateUser`, then calls `complete_profile`; the database refuses a profile without a verified email and a password. A signed-in user without a profile is routed to step 3, so the app must know locally whether setup is complete in order to open offline (PRD 4.6). Abandoned signups hold no username.
**Considered:** collect everything first and remove the unverified account before signing up again (needs a signed-out call that deletes accounts).

### Q74. Entering an email that already has an account
**Decision:** If the email belongs to a finished account (verified, with a profile), step 1 shows "already registered" with a route to Login and sends no code. There is no login by code. A verified, unfinished account is not "registered": it gets a code and resumes at step 3.
**Implications:** step 1 calls `is_email_registered` before requesting a code. The no-login-by-code rule is enforced by the app only: someone who controls the mailbox can call the auth API directly and get a session, which grants nothing that Forgot password (Q7) doesn't.
**Considered:** letting a registered user sign in with the code.

### Q75. Passwords set before verification
**Decision:** A password set on an account before its email is first verified is discarded at verification.
**Implications:** anyone can call the auth API's password signup with someone else's address, and GoTrue keeps that password if a signup code is later entered. A database trigger on `auth.users` clears it. Accounts an admin creates as already confirmed keep theirs.
**Considered:** relying on GoTrue, which drops the password on some verification paths only.

### Q76. Telling a wrong code from an expired one
**Decision:** The server returns the same error for a wrong, superseded or expired code (`otp_expired`), so the app records when it last sent a code. A rejection more than 1 hour (Q46) after that shows "expired"; otherwise it shows "wrong". Applies to the signup code screen. Reset password keeps its single "wrong or expired" message.
**Implications:** the send time is kept by the app with an injected clock. A code replaced by a resend shows as "wrong".
**Considered:** one combined message.

### Q77. How a reset sets the password
**Decision:** The last step of Forgot password calls the database function `reset_password(p_password)` and not the auth API's `updateUser(password)`. `updateUser` signs out every other session of the account and has no setting to turn that off, which would break Q7 and Q8. Decided during S-11 (PR #62).
**Implications:** the function is `security definer` and writes the bcrypt hash to `auth.users.encrypted_password`, a table Supabase owns, so a GoTrue change to how it stores passwords can break it. It updates only the caller's row, needs a session that verified an emailed code less than 1 hour ago (Q46), takes 8-72 bytes and is not executable by `anon`. The hosted project needs migration `20261226000000_reset_password.sql` at deploy. Signup step 3 (Q73) still uses `updateUser`, so an unfinished account that resets its password and then finishes signup has its other sessions signed out there.
**Considered:** keeping `updateUser` and amending Q7 to accept that other devices are signed out.

### Q78. Web build for development
**Decision:** The Flutter web platform is enabled as a development and manual testing aid, because the Android emulator and local Supabase together are too heavy for the development machine. Android stays the only target (Q43): web is not shipped, has no acceptance criteria and is not built in CI.
**Implications:** the app must keep starting in a browser, so Android-only code, Firebase push in particular, is skipped with `kIsWeb`. `web/sqlite3.wasm` and `web/drift_worker.js` come from the `sqlite3` and `drift` GitHub releases that match the versions in `pubspec.lock`, and are replaced when those packages are upgraded. Push, notification taps, the system back button, the soft keyboard and app lifecycle behavior are still tested on Android.
**Considered:** testing only on the emulator or a real phone; adding a web build to CI.

### Q79. Profile visibility after unfriending
**Decision:** Users who share a conversation can read each other's name and username, also after unfriending, because Q21 keeps the chat listed. Decided after M3 (2026-12-28).
**Implications:** S-21 (issue #25) extends the `profiles` select policy. Without it, a device with no cached profile could not show who a read-only chat is with, since the S-14 policy covers only friends and pending requests. Users with no conversation, friendship or request between them still can't read each other, and there is still no way to list all profiles (Q10). Accepted cost: each user can see the other's later display name changes.
**Considered:** copying the name onto the conversation; relying on the local cache (lost on logout or a new device).

### Q80. Live updates by database broadcast
**Decision:** For friends and messages, database triggers broadcast to a private per-user Realtime topic; the app does not subscribe to tables with `postgres_changes`, because Realtime can't filter deletes or apply RLS to them. Decided after M3 (2026-12-28).
**Implications:** friends are built this way (S-20, PR #75, migration `20261227200000_friend_realtime.sql`): triggers on `friend_requests` and `friendships` send an empty `friends_changed` broadcast to `friends:<user id>` of both people, the app refetches into Drift, and a `select` policy on `realtime.messages` limits joining a topic to its owner. Messages follow the same approach (S-26). Catch-up on resume and reconnect still applies (Q36). Cost: each new live table needs a trigger.
**Considered:** table subscriptions for messages only; table subscriptions for both.

### Q81. Username in the chat app bar
**Decision:** The chat app bar shows the friend's @username as a muted second line under the display name, styled like the Friends row. Read-only chats with former friends show it too. The Chats list is unchanged. Extends Q9; decided with issue #111 (2026-12-30).
**Implications:** The username is cached with the conversation (Drift `Conversations.peerUsername`), read alongside the display name under the same access rule (Q79). A chat cached before this column has none until its next sync, and shows only the name until then; a friend's comes from the friend list meanwhile.
**Considered:** Also in the Chats list; only in chats with current friends.

### Q82. App name
**Decision:** The app is called "Dusk Chat" wherever users see its name: launcher label, splash wordmark, notifications, web title and email sender. Decided by the user on 2026-12-31.
**Implications:** Internal identifiers keep the old name: the application ID `com.sundarlucifer.chat_app` (registered in Firebase), the Dart package, the local database name, the log prefix and the Supabase `project_id`.

### Q83. In-app notification
**Decision:** While the app is in the foreground, a new message, a received friend request and an accepted friend request each show an in-app notification: a card over the top of the current screen with the sender's avatar and name, and the message text or "Sent you a friend request" / "Accepted your friend request". Message notifications are not shown in that message's own chat or on the Chats tab; friend notifications are not shown on the Friends tab. Those screens update live. It hides after 4 seconds (touch and screen reader exceptions in PRD 3.5), on swipe up, or on tap; a newer one replaces it. A tap routes like a tap on the Android notification (Q28). It comes with one light haptic that follows the phone's touch feedback setting, and no sound. Decided by the user with issue #110 (2027-01-02).
**Implications:** The source is the foreground FCM data message (`FirebaseMessaging.onMessage`), which already carries the sender and text (Q62, Q63); Realtime broadcasts are empty and can't be told apart from a catch-up (Q80). So only the device holding the push token shows it (Q8), a push FCM drops shows nothing, the web build has none (Q78), and it works with Android notifications off. A push sent more than 1 minute ago is ignored, so messages caught up after a reconnect only update the unread counts; a phone clock that is off by more than that can hide notifications (accepted). No server, payload or schema change.
**Considered:** an Android notification in the foreground; Realtime as the source; showing messages on the Chats tab too; messages only; sound; no haptic; an in-app setting.

### Q84. Chats tab badge
**Decision:** The Chats tab shows a badge with the number of chats that have unread messages, styled like the Friends tab badge but capped at "99+" like the unread badge on chat rows (the Friends tab badge keeps its cap of "999+"). Hidden at zero. Decided by the user with issue #110 (2027-01-02).
**Implications:** Derived in the app from the cached per-chat unread counts (Q66), so it also shows offline. It counts chats, not messages; read-only chats with unread messages count.
**Considered:** the total of unread messages; a dot without a number.

### Q85. Stacked message notifications (v2)
**Decision:** Planned for v2, not v1: a chat's Android notification lists its recent unread messages instead of only the newest. It stays one notification per chat, and tapping it still opens the chat. v1 keeps replacing (Q28). Decided by the user (2027-01-02).
**Implications:** No preparatory work in v1. Each push carries only its own message (Q62), so the app has to keep the recent texts per chat between background handler runs, and clear them when the chat is opened and on logout. The lock-screen version still hides the text (Q27). The number of messages listed is open. The in-app notification is not affected (Q83).
**Considered:** keeping only the newest message in v2 too.

## Open items
Nothing blocks the PRD.

### Prerequisites that need the user
- GitHub repo and `gh` access, before step 3 (Q41)
- Designs for every screen and state in `design/`, reviewed by the user, after the PRD and before step 3 (Q33, Q34)
- Firebase project, before the push tickets
- Hosted Supabase project, Gmail app password, signing key and a real phone, for the deploy milestone (Q2, Q4, Q6, Q42)

### Accepted risks
- First real-phone test is at the deploy milestone, so device-only push bugs surface late (Q4)
- Free hosted Supabase projects pause when inactive (Q2)
- Verification and reset codes may land in spam (Q6)
- Push goes only to the most recently opened device; opening another device takes it over (Q8)
- A declined person can re-send friend requests repeatedly (Q13)
- An abandoned unfinished signup leaves an account with no profile, which is never cleaned up (Q73)
- A password reset does not sign out other sessions, and abandoning the reset midway leaves the user signed in (Q7)
- After an offline "Log out anyway", message previews can keep arriving on the logged-out device (Q29)
- Bugs found during the week of real use are follow-up work, not part of v1 done (Q1)
