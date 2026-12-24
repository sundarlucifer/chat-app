## S-14: Server side of friend data and search
Labels: area:friends
Blocked by: S-7
Read: PRD 3.2 (flows, constraints); Q10, Q13, Q52

Scope:
- Friend request and friendship tables, one pending request per sender-recipient pair.
- RLS: read only rows you are part of; no direct client inserts.
- Policies or functions that let a user see name and username of friends and request counterparts, and nobody else.
- Exact, case-insensitive username search function returning the user and relation: none, self, friends, outgoing, incoming, or not found.

Out of scope: mutating functions (S-15).

Acceptance:
- [ ] Search returns the right relation for each of the six cases (pgTAP).
- [ ] Unverified accounts are never returned.
- [ ] A client can't list profiles or read others' requests or friendships.
- [ ] Clients can't insert friendships or requests directly.

Covers: AU8, FR1, FR3, FR17, XC3

## S-15: Server side of friend actions
Labels: area:friends
Blocked by: S-14
Read: PRD 3.2 (flows, constraints); Q11-Q14, Q53

Scope:
- Atomic functions: send, cancel, accept, decline, unfriend.
- Send to a pending-in pair makes them friends and removes both requests.
- Missing request on cancel, accept or decline returns a distinct "request gone" result.

Out of scope: push triggers (S-37), UI.

Acceptance:
- [ ] Send creates one pending request; a duplicate, self, friend or unverified target is rejected.
- [ ] Crossing and simultaneous sends produce exactly one friendship and no requests (concurrency test).
- [ ] Accept creates the friendship; decline and cancel only delete.
- [ ] A missing request returns "request gone".
- [ ] Re-requesting works after decline, cancel and unfriend.
- [ ] Only the sender can cancel and only the recipient can accept or decline.

Covers: FR3, FR4, FR5, FR6, FR7, FR8, FR9

## S-16: Add friend search screen
Labels: area:friends
Blocked by: S-10, S-14
Read: PRD 3.2; Q10, Q51, Q52; PNGs `add-friend_*`

Scope:
- Search field: strip leading "@", lowercase, format check before any call.
- States: idle, typing, invalid format, searching, offline, error, and each result variant.
- Action buttons are rendered but wired in S-18.

Out of scope: actions (S-18).

Acceptance:
- [ ] "@Alex" searches `alex`.
- [ ] Invalid format shows an inline error and makes no call.
- [ ] Every result variant matches its PNG.
- [ ] Offline and error states show, with "Try again" on error.

Covers: FR1, FR2, FR13, OF5

## S-17: Friends tab lists
Labels: area:friends
Blocked by: S-10, S-14
Read: PRD 3.2; Q49, Q50; PNGs `friends_loading`, `friends_populated`, `friends_no-friends`, `friends_no-requests`, `friends_empty`, `friends_error`, `friends_offline`

Scope:
- Drift tables for friends and requests, filled by a fetch on open; UI reads Drift streams only.
- Sections Incoming, Outgoing, Friends with ordering and empty rules; "Add friend" entry.
- Loading only on first load with an empty cache.

Out of scope: row actions (S-18, S-19), Realtime and badge (S-20), opening a chat (S-23).

Acceptance:
- [ ] Friends are A-Z case-insensitive by display name; requests are newest first.
- [ ] Empty request sections are hidden; an empty Friends section offers "Add friend".
- [ ] Cached lists show offline with no spinner.
- [ ] A first-load failure shows an error with "Try again".

Covers: FR13, FR14, FR15, XC2

## S-18: Friend request actions
Labels: area:friends
Blocked by: S-15, S-16, S-17
Read: PRD 3.2; Q13, Q52, Q53; PNGs `friends_in-progress`, `friends_action-error`, `friends_request-gone`, `friends_held`, `add-friend_sending`, `add-friend_send-error`, `add-friend_request-gone`

Scope:
- Send, cancel, accept, decline, with one implementation shared by both screens.
- Per-row progress, errors, offline state, "Request no longer exists" plus refresh.

Out of scope: unfriend (S-19).

Acceptance:
- [ ] Each action updates both screens and the cached lists.
- [ ] A gone request shows "Request no longer exists" and refreshes.
- [ ] Offline, actions show the offline state and queue nothing.
- [ ] A crossing send shows the user as a friend.
- [ ] A row in progress can't be tapped twice.

Covers: FR7, FR8, FR10, FR13, OF5

## S-19: Unfriend from the Friends row
Labels: area:friends
Blocked by: S-18
Read: PRD 3.2; Q12, Q15, Q21; PNGs `friends_unfriend-confirm`, `chat_unfriend-confirm`, `chat_unfriend-progress`, `chat_unfriend-error`, `chat_unfriend-offline`

Scope:
- Long-press a friend row to open a confirmation dialog: confirm, cancel, in progress, offline, error.
- Dialog is reusable from the chat app bar (S-30).

Out of scope: read-only chat (S-30).

Acceptance:
- [ ] Unfriend happens only after confirming.
- [ ] Success removes the friend from the cached list.
- [ ] Offline and error states show and leave the friendship intact.
- [ ] No "unfriended" wording is shown to the other person.

Covers: FR11, FR12, FR13

## S-20: Friends live updates and offline banner
Labels: area:friends
Blocked by: S-17
Read: PRD 3.4; Q28, Q36, Q58; PNGs `friends_reconnecting`, `friends_offline`

Scope:
- Sync layer: ordered steps run on app open, resume, reconnect and Realtime reconnect. Friends and requests are the first step; messaging adds steps at S-26.
- Realtime subscription for friend data, writing into Drift.
- Incoming-count badge on the Friends tab.
- "No connection" and "Reconnecting..." banner as a shared widget, used on Friends.

Out of scope: message sync (S-26).

Acceptance:
- [ ] Requests and friendships changed elsewhere appear live, and the badge updates.
- [ ] Changes made while offline or backgrounded appear after catch-up.
- [ ] The banner shows "Reconnecting..." until catch-up finishes, then hides.
- [ ] A network failure during catch-up returns to "No connection".
- [ ] A dropped subscription is repaired by catch-up.

Covers: FR16, OF7, OF8, OF9
