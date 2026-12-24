## S-31: Server side of read receipts
Labels: area:chat
Blocked by: S-21
Read: PRD 3.6 (flows, constraints); Q66, Q70

Scope:
- Read pointer table (one row per user per conversation).
- Update function: participants only, `greatest(old, new)`, capped at the conversation maximum, allowed after unfriend.
- Server-computed unread count per conversation; both pointers readable by participants.

Out of scope: client (S-32, S-33).

Acceptance:
- [ ] The pointer never decreases.
- [ ] A value above the maximum is capped.
- [ ] Non-participants can't call the function or read pointers; no direct writes.
- [ ] Unread count excludes own messages.
- [ ] The update works after an unfriend.

Covers: RR4, RR5, RR6, RR9

## S-32: Mark as read and unread badges
Labels: area:chat
Blocked by: S-27, S-29, S-31
Read: PRD 3.6; Q24, Q57, Q66; PNGs `chats_populated`, `chat_new-messages`

Scope:
- Mark read only when the chat is on screen, app foreground, at the bottom, online.
- Triggers: open, resume, reconnect, scroll to bottom, new message at bottom. Send only if it raises the pointer; drop failures silently; queue nothing.
- Chats unread badge from the server count, "99+" cap, live and after catch-up.

Out of scope: "Seen" (S-33).

Acceptance:
- [ ] Opening an unread chat online clears its badge.
- [ ] Scrolled up, backgrounded or offline, nothing is marked.
- [ ] It is marked at the next qualifying trigger, including after a failed call, with no error UI.
- [ ] The badge updates live and shows "99+" above 99.

Covers: RR1, RR2, RR3, RR10, MS1, MS18

## S-33: "Seen" label
Labels: area:chat
Blocked by: S-32
Read: PRD 3.6; Q23, Q25, Q67; PNGs `chat_populated`, `chat_read-only`

Scope:
- Cache the other person's pointer in Drift; update by Realtime and catch-up.
- One "Seen" under my newest sent message at or below that pointer.

Acceptance:
- [ ] "Seen" appears once, without a time, and moves down as the pointer advances.
- [ ] Pending and failed messages never show it.
- [ ] It updates live and after catch-up on resume and reconnect.
- [ ] It stays after an unfriend.
- [ ] No setting disables receipts.

Covers: RR7, RR8, RR9, RR11, RR12
