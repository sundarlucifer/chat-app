# Design tokens ("Dusk")

Source of truth: `mockups.html` (Q33). Run `./render.sh` to regenerate `png/` and `overview/`; it needs `chromium` and must run outside the Claude Code Bash sandbox. `png/` and `overview/` are generated and not committed; render them if missing. Dark theme only (Q35). Base frame 360x800 dp.

## Colors

| Token | Hex | Use |
|---|---|---|
| background | `#12131c` | Screen background |
| surface | `#1c1e2b` | Inputs, code cells, back button |
| surface-2 | `#272a3b` | System message bubbles, disabled button |
| line | `#3b405a` | Dividers, inactive dots |
| text | `#f4f1ea` | Main text |
| muted | `#a3a7bf` | Supporting text, labels |
| accent | `#ffae70` | "You": primary button, text links, focus outline |
| on-accent | `#2b1606` | Text on accent |
| peer | `#a5adff` | "Them": logo, informational icon |
| error | `#ff8089` | Error outline, error text and icons |
| success | `#7fd8be` | Success icon |
| disabled | `#7b809d` | Disabled button and link text |
| placeholder | `#6d7290` | Input placeholder |
| avatar | `#2c2e52` | Avatar fill |
| on-accent-muted | `#7a4a26` | Time and pending clock in an own bubble |

## Typography

Fonts are bundled in `fonts/` (OFL); the app's `pubspec.yaml` loads them from there.

| Use | Font | Weight | Size / line height (sp) |
|---|---|---|---|
| Heading | Bricolage Grotesque | 700 | 34 / 38, letter spacing -0.6 |
| Screen title | Bricolage Grotesque | 700 | 28 / 32, letter spacing -0.4 |
| Pushed screen title (beside a back button) | Bricolage Grotesque | 700 | 22 / 28 |
| Splash wordmark | Bricolage Grotesque | 700 | 28 / 32, letter spacing -0.5 |
| Empty state title | Bricolage Grotesque | 700 | 22 / 28 |
| Code digit | Bricolage Grotesque | 600 | 26 |
| Avatar initials | Bricolage Grotesque | 700 | 16 |
| Chat app bar name | Figtree | 700 | 17 |
| Chat app bar @username (muted) | Figtree | 400 | 13 / 18 |
| Chat day label (muted) | Figtree | 600 | 12 / 16 |
| Button | Figtree | 700 | 16 |
| Small button | Figtree | 700 | 13 |
| Input value | Figtree | 400 | 16 / 24 |
| Subtitle | Figtree | 400 | 15 / 22 |
| Body | Figtree | 400 | 14 / 20 |
| Label, helper | Figtree | 500 / 400 | 12 / 16 |
| List section header | Figtree | 700 | 12 / 16 |
| List row `@username` | Figtree | 400 | 13 / 18 |
| List row status ("Pending") | Figtree | 400 | 12 / 16 |

Bricolage Grotesque styles set the optical size (`opsz`) to their font size.

## Shapes and spacing

- Tab bar: 80 high, surface; selected tab has a surface-2 indicator with radii 16 except bottom-right 4, accent icon and text-colored label. Both tabs can carry a count badge (the unread badge's style, 2 above the indicator, its right edge 10 inside the indicator's): chats with unread messages on Chats, incoming requests on Friends. Chats caps at "99+" (Q84), Friends at "999+". None at zero. The number follows the system text size up to 1.3x, like the tab labels, so the badge stays 20 high.
- Screen side padding 24; gap between fields 12; button top margin 24.
- Primary button: height 56, radii 24 except bottom-right 6 (shaped like a sent message).
- System message (errors, notices): radii 20 except bottom-left 6 (shaped like a received message). Title Figtree 700 14, body 13, muted.
- Input: height 60, radius 16, label inside, 1.5 outline only on focus or error. The label is accent on focus, error color in error (error wins). Disabled: fill, label, value and suffix at 0.55 opacity; helper text at full strength. A failed save is not a field error: the outline and label stay as they are and only the message below is error color. The cursor stays accent.
- Code input: six 44x60 cells, radius 14, grouped 3 + 3.

## Chats and Chat

- Own bubble: accent, radii 20 except bottom-right 6. Peer bubble: surface-2, radii 20 except bottom-left 6. Max width 280, 15/21, time 11 / 15 inside the bubble. Peer time is muted. Day label: 16 above, 12 to the first bubble below it. "Seen": 4 below my bubble, end-aligned 4 inside its right edge, 11 / 20, weight 600, muted.
- Composer: 8 above and below, 16 left, 12 right, above the system inset; 8 between the message list and it. Field: surface, radius 24, min height 48, padding 18 x 12, input value style, placeholder "Message", grows to 6 lines then scrolls. Counter: inside the field under the text, end-aligned, Figtree 400 11 / 24 muted, 4 below the text. Send: 48x48, shaped like a sent message (radii 24 except bottom-right 6), accent with an on-accent 22 arrow; disabled is surface-2 with a disabled-color arrow.
- Errors inside a thread are never bubble-shaped (they would read as the peer): load-older error is a centered outlined chip: 34 high, radius 16, 1 line outline, 14 x 6 inside it, muted 12 / 20 with a 700 accent "Try again" 8 after (wrapping when narrow), 8 above and below; all of it retries.
- Load-older spinner: 22, 2.5 stroke, peer on a line track, centered at the top of the thread with 8 above and below.
- Chat app bar: 64 high, 1 surface bottom border; 36x36 avatar with radii 18 except bottom-left 6, initials 13, 12 before the name. Under the name, the muted @username, styled like a Friends row's, in every chat, read-only ones included; each line ellipsizes.
- Read-only chat (no longer friends): in place of the composer, a 1 surface top border, then "You can't message this person" in body 14 muted, centered, 20 above and below, 24 at the sides.
- Chat app bar menu (friends only): a muted three-dot button, 4 from the edge. Its menu is the message menu's surface and item, 12 from the screen edge, with a person-remove icon on "Unfriend".
- Links: underlined, in the color of the text around them.
- "New messages" pill: shown when messages arrived below a scrolled-up thread; centered, 12 above the composer block; peer fill, 36 high, radius 18, padding 16 horizontal, 18 down arrow, 6, "2 new messages" 13/700, both in the background color; shadow offset 0 6, blur 20, #0008. Its tap target extends 6 above and below.
- Failed: error-colored icon 8 beside the bubble. Pending: clock icon in place of the time.
- Held message (long press): the screen is dimmed by the scrim; the bubble stays bright, ringed 2 wide in text color, 2 away, following its corners
- Message menu: surface-2, radius 16, the floating shadow (offset 0 12, blur 32), min width 176, padding 8 vertical; 8 above the ring (below it if no room), aligned to the message's side, 12 from the screen edges
- Menu item: height 48 min, padding 16 horizontal, icon 18, gap 12, 15/w600; "Discard" in error color
- Avatar: 48x48, initials (first and last word) in Bricolage Grotesque 700 16, avatar fill with peer text, radii 24 except bottom-left 8. Unread badge: peer fill.
- Banner: 28 high, surface, under the app bar. Tabs: Chats and Friends; Settings icon in the Chats app bar.
- Chat row: padding 14 x 24 (76 high), 4 above the first and below the last; avatar, 14, then name (16/700, 20 high) over a one-line preview (14/20 muted) 1 below. Time: 12 muted at the end, on the name's baseline, 14 after the text, which both lines stop before; above 1.3x text scale it goes under the preview instead. Its wording: today the time, then "Yesterday", the weekday within a week, else "12 Dec" (with the year if not this one). Before a pending preview: clock 13 muted, 7 gap; before a failed one: "!" 14/700 error, 6 gap. Unread: time peer 600, preview in text color 500, and the count badge (20 high, min 20 wide, padding 6, peer fill, background-colored 11/700, "99+" above 99) 6 under the time at the end, or beside the time under the preview above 1.3x. Empty: logo 72.

## Friends, Add friend, Settings

- Small button: height 36, min width 96; primary is shaped like a sent message, secondary is a surface-2 pill.
- Incoming rows put Accept and Decline under the name; outgoing rows put "Pending" and Cancel at the end. Add friend opens from the Friends app bar.
- Transient notices ("Request no longer exists", row action errors): received-message bubble floating above the bottom edge or tabs, with a shadow (offset 0 12, blur 32, `#000000aa`).
- Search result: centered card shaped like a received message: surface, radii 28 except bottom-left 8, padding 24. Avatar 72x72, radii 36 except bottom-left 12, initials 24. Name in the pushed-screen title style, @username muted body, note muted body 600. Its full-width button is 48 high; paired buttons are small, 8 apart.
- Destructive confirmations share one dialog; the confirm button is error-filled. Dialog: surface, radii 28 except bottom-left 8, scrim `#07070b` at 70%. Confirm button: height 44, radii 20 except bottom-right 6, on-accent text. Cancel is an accent text button. A notice under the message is error-colored 13 / 20 text, 8 after its 20 icon. When there is nothing to go back to (log out after the session has gone), Cancel is omitted and the dialog can't be dismissed.
- Log out: outlined pill, height 48, 1.5 line outline, error text, above the version.

## Notifications

Rendered by Android; the mockups fix content only, not system styling. Small icon: monochrome two-bubble logo; color: peer.

## In-app notification

Drawn by the app (Q83); PNGs `in-app_*`. A received message that floats over any screen, dialogs and scrim included.

- Card: surface-2, 1 line border, radii 20 except bottom-left 6, the floating shadow (offset 0 12, blur 32, `#000000aa`). 8 below the status bar, 12 from the screen edges. Padding 12, right 16. The whole card is the tap target.
- Avatar: the chat app bar's (36x36, initials 13), centered vertically, 12 before the text.
- Name: 14/20, 700, text color, 1 line. Text: 14/20, 400, muted, up to 2 lines. Both ellipsize.
- Motion (not in the PNGs): slides down from above the screen in 250 ms (ease-out) and back up in 200 ms (ease-in); follows the finger on a swipe up. A replacement cross-fades its content in 150 ms, in place. No movement when animations are off.

## Designed so far

Every screen and state in PRD section 3.
