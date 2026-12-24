## S-21: Server side of messaging
Labels: area:chat
Blocked by: S-15
Read: PRD 3.3 (flows, constraints); Q11, Q17, Q18, Q61, Q69

Scope:
- Conversations and messages tables; conversation ID per Q69, upserted on first send.
- Send function: participant and friendship check, non-empty and 4,000 limit, sequence from the locked conversation counter, idempotent on client message ID, server receive time.
- Distinct error codes for the two permanent rejections (not friends, validation).
- RLS: read only your own conversations and messages.

Out of scope: client (S-22), read pointers (S-31), push (S-36).

Acceptance:
- [ ] Concurrent inserts get consecutive, commit-ordered numbers.
- [ ] A repeated client ID returns the existing row.
- [ ] Simultaneous first messages create one conversation.
- [ ] A non-friend, empty or 4,001-character send is rejected with its error code.
- [ ] Others can't read the conversation or its messages, or insert directly.

Covers: MS4, MS6, MS11, MS16, MS22, OF4

## S-22: Message repository and outbox
Labels: area:chat
Blocked by: S-6, S-21
Read: PRD 3.3 (flows), 3.4 (flows), 4.2; Q18, Q20, Q21, Q31, Q61, Q69

Scope:
- Drift tables for conversations, messages and outbox.
- One repository that is the only reader and writer of message bodies.
- Outbox: persist, send one at a time per chat oldest first; success records sequence and time; permanent rejection marks failed; anything else stays pending; expired session refreshes and retries.
- `flush()` is called after send; other triggers come in S-26.

Out of scope: UI (S-23, S-24).

Acceptance:
- [ ] Queued messages survive an app restart and send in write order.
- [ ] Network, timeout, 5xx and unknown errors leave a message pending, never failed.
- [ ] Not-friends and validation rejections mark it failed and it is not retried.
- [ ] A lost response followed by a retry yields one message.
- [ ] A rejected refresh keeps the outbox.

Covers: MS5, MS7, MS8, MS9, MS21, OF2, OF4, OF10

## S-23: Chat screen
Labels: area:chat
Blocked by: S-19, S-22
Read: PRD 3.3; Q15, Q55; PNGs `chat_populated`, `chat_pending`, `chat_empty`, `chat_loading`, `chat_offline`

Scope:
- Open from a Friends row; app bar with display name.
- Message list from Drift: newest at bottom, own right, day separators, HH:mm, pending clock.
- Empty "Say hi", first-load and offline states. No server conversation is created by opening.

Out of scope: composer (S-24), paging (S-28), menus (S-25, S-30).

Acceptance:
- [ ] A friend with no messages opens an empty chat and creates nothing on the server.
- [ ] Day separators and times follow device local time and 12h/24h setting.
- [ ] Pending messages show the clock and no time, below sent ones.
- [ ] Cached messages show offline with the banner and no spinner.

Covers: MS3, MS7, MS13, OF1

## S-24: Composer
Labels: area:chat
Blocked by: S-23
Read: PRD 3.3; Q17, Q56; PNGs `chat_typing`, `chat_typing-long`, `chat_near-limit`

Scope:
- Multiline field to about 6 lines, 4,000 hard cap, counter from 3,800, Enter inserts a newline.
- Send trims, queues via the repository, shows pending at once, scrolls to bottom.
- Works offline.

Out of scope: failed state (S-25).

Acceptance:
- [ ] The 4,001st character can't be entered, including by paste.
- [ ] The counter appears at 3,800.
- [ ] Send is disabled for whitespace-only text; sent text is trimmed with emoji and line breaks kept.
- [ ] A sent message appears pending at once, then sent with the server time.

Covers: MS5, MS11, MS12, OF2

## S-25: Failed messages, message menu, unsent log out
Labels: area:chat
Blocked by: S-13, S-24
Read: PRD 3.3, 3.1 (log out); Q16, Q21, Q29; PNGs `chat_failed`, `chat_held-failed`, `chat_held-sent`, `settings_unsent-confirm`

Scope:
- Failed bubble with red "!".
- Long-press: Copy on any message; Discard on pending or failed (local only).
- Log out with unsent messages confirms with the count first, online or "anyway".

Out of scope: edit or delete for everyone (not in v1).

Acceptance:
- [ ] Failed messages show the indicator and are never resent.
- [ ] Discard removes a pending or failed message locally and from the outbox; sent messages don't offer it.
- [ ] Copy puts the text on the clipboard.
- [ ] Log out with unsent messages shows the count and can be cancelled.

Covers: AU14, MS9, MS10, OF12

## S-26: Message catch-up and live updates
Labels: area:chat
Blocked by: S-20, S-24
Read: PRD 3.3, 3.4; Q20, Q22, Q36

Scope:
- Add to the S-20 sync layer: flush outbox, then fetch conversations and messages above the newest cached sequence, paged, no gaps.
- Realtime for new messages, writing into Drift.
- Banner on Chat.

Out of scope: older pages (S-28), unread counts (S-31, S-32).

Acceptance:
- [ ] Incoming messages appear live in an open chat.
- [ ] After being offline with more than one page of new messages, all arrive with no gaps or duplicates.
- [ ] Pending messages send on app open, resume and reconnect, including after the app was killed.
- [ ] Nothing syncs or sends while the app is closed.
- [ ] A dropped subscription is repaired by catch-up.

Covers: MS8, MS18, OF2, OF3, OF7, OF8, OF9, OF11

## S-27: Chats tab
Labels: area:chat
Blocked by: S-26
Read: PRD 3.3; Q15, Q54; PNGs `chats_*`

Scope:
- Rows: avatar, name, one-line preview, time; pending clock or failed "!" before the preview.
- Newest first; only conversations with messages, including unsent-only.
- Loading, empty (hint to Friends), offline, reconnecting and error states.

Out of scope: unread badge (S-32).

Acceptance:
- [ ] Only conversations with a message are listed, newest first.
- [ ] A pending or failed newest message shows its icon and local creation time.
- [ ] Tapping a row opens that chat.
- [ ] Offline, the list renders from cache with the banner and no spinner.
- [ ] All listed states match the PNGs.

Covers: MS1, MS2, OF1, XC2, XC5

## S-28: History paging
Labels: area:chat
Blocked by: S-26
Read: PRD 3.3; Q22; PNGs `chat_loading-older`, `chat_older-error`

Scope:
- A fresh device fetches the latest ~50 messages per conversation.
- Scroll-up fetches the previous ~50 and caches them; spinner and retry at top.

Acceptance:
- [ ] A fresh login shows the latest page of each conversation.
- [ ] Scrolling up loads older pages until the first message, without jumping.
- [ ] A failed page shows a retry that works.
- [ ] Cached older pages load offline.

Covers: MS17

## S-29: Scroll behavior and links
Labels: area:chat
Blocked by: S-26
Read: PRD 3.3; Q17, Q57; PNGs `chat_new-messages`

Scope:
- Auto-scroll only at the bottom or after own send; otherwise a "New messages" pill with a count that jumps down.
- Tappable URLs open in the browser.

Acceptance:
- [ ] Scrolled up, an incoming message doesn't move the list and the pill counts it.
- [ ] Tapping the pill goes to the bottom and hides it.
- [ ] At the bottom, incoming messages auto-scroll.
- [ ] URLs open in the browser; surrounding text stays selectable through the message menu.

Covers: MS14, MS19

## S-30: Read-only chat and app-bar Unfriend
Labels: area:chat
Blocked by: S-26
Read: PRD 3.3, 3.2 (unfriend); Q15, Q21; PNGs `chat_read-only`, `chat_menu`

Scope:
- App-bar menu with Unfriend (friends only), using the S-19 dialog.
- When the cached friendship is gone, replace the composer with "You can't message this person"; restore it on re-friending.

Acceptance:
- [ ] Unfriend from the chat asks for confirmation and makes the chat read-only.
- [ ] The other side becomes read-only live or after catch-up, without "unfriended" wording.
- [ ] History stays visible and the chat stays listed.
- [ ] Re-friending restores the composer; failed messages stay failed.

Covers: FR11, FR12, MS9, MS15
