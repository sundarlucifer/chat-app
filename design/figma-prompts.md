# Figma agent prompts

Prompts for Figma's agent (Step 2.5). Each prompt in a fenced block is under 2,000 characters (the agent's input limit), so paste one block at a time into the same Figma file, in order. Prompt 1 defines the design system; every later prompt reuses it.

- Figma file: key `zuvd6BtphgojdO5S15g2qf` ("chat-app-agent"), "Page 1".
- Agents can read the file through the Figma MCP (see Q69 in `ALIGNMENT.md`). Tokens and exports live in `tokens.md`.
- Screens and states come from `PRD.md` (3.1-3.6). The PRD wins over any design.
- After each prompt: read the new frames through the MCP, export the PNGs into `design/<area>/` named `screen_state.png`, and update the Screens table in `tokens.md`.

## Status

| # | Prompt | Status |
|---|---|---|
| 1 | Design system | Done |
| 2 | Auth: Login, Sign up, Verify email | Done (exported to `design/auth/`) |
| 3 | Chats list and Chat | TODO |
| 4 | Friends, Add friend, Unfriend dialog | TODO |
| 5 | Splash, Forgot/Reset password, Settings, dialogs, push | TODO |
| 6 | Shared error, loading and offline states | TODO |

Known follow-ups from reviewing prompt 2: the Sign up "field errors" frame shows a capitalized username (the app auto-lowercases); Login unverified/offline, Sign up submitting/offline/server error and Verify submitting/offline frames are missing (prompt 6 covers them).

## Prompt 1: design system (done)

```
Design a mobile UI system for "chat-app", a private 1:1 text chat app. Android, portrait, 360x800 frames. DARK THEME ONLY. Custom look, not stock Material. Calm, minimal, high-contrast text on deep neutral backgrounds, one distinctive accent color (not default purple) for primary buttons, own bubbles, active tab, badges. Radii 12-16px for inputs/cards, 20px for bubbles. 4/8px grid. One sans font (Inter), max 4 sizes.

Create variables: background, surface, surface-variant, border, text-primary, text-secondary, accent, on-accent, error, success; text styles; spacing; radii.

Build a component sheet:
- Buttons: primary, secondary, text, destructive; default/disabled/loading
- Text input: default, focused, filled, error (inline message), disabled
- Initials-only avatar in colored circle (40, 48px). No photos anywhere.
- Bottom nav: Chats, Friends (Friends can show a count badge)
- Banners: "No connection" (error tone), "Reconnecting..." (neutral)
- List row: avatar, title, subtitle, trailing
- Bubbles: theirs (left, surface), mine (right, accent), each with HH:mm. Mine variants: sent, pending (clock icon, no time), failed (red "!" and Discard)
- Day separator chip ("Today")
- Unread badge pill (max "99+")
- State block: icon, message, "Try again" button
- Dialog: title, text, Cancel + confirm
Name components clearly; later prompts reuse them.
```

## Prompt 2: auth screens (done)

```
Using the existing design system and components, design these screens (360x800):
1. Login: email, password, "Log in" button, "Forgot password?" link, "Create account" link. Variants: default; error "Invalid email or password"; submitting (button loading).
2. Sign up: email, password (min 8), display name (1-30 chars), @username (3-20 chars, a-z 0-9 _) with helper "Permanent, can't be changed later". Variants: default; field errors; error "This email is already registered" with a "Log in" link.
3. Verify email: text says a 6-digit code was sent to the email address, 6-box code input, "Verify" button, "Resend code" disabled with countdown "Resend in 0:45". Variants: default; wrong code error; expired code error; resend available.
Use realistic sample data. Name frames like "Login / invalid credentials".
```

## Prompt 3: Chats list and Chat

Reuse the app header, status bar and bottom nav already used on the auth and sheet frames.

```
Using the existing design system, design:
1. Chats tab: app bar "Chats" with a settings icon, ~6 conversation rows (avatar, display name, one-line ellipsized last message, time on right, unread badge under time). One row has a clock icon before the preview, one a red "!". Bottom nav. Variants: populated; empty ("No chats yet. Add a friend to start chatting", button to Friends); offline (with "No connection" banner).
2. Chat: app bar with back arrow, small avatar, friend name, overflow menu (Unfriend). Messages with day separators, mine/theirs bubbles, a small "Seen" label under my newest read message. Composer: multiline field (grows to ~6 lines), send button disabled when empty. Variants: populated; empty ("Say hi to Alex"); offline with pending bubbles and banner; failed message; read-only (composer replaced by "You can't message this person"); "New messages" pill above composer; counter "3,850 / 4,000" near the limit; message long-press menu.
Realistic sample chats. Bubble times as HH:mm.
```

## Prompt 4: Friends

```
Using the existing design system, design:
1. Friends tab: app bar "Friends" with an add-friend icon button, bottom nav. Sections in order: "Incoming requests" (rows with Accept and Decline), "Outgoing requests" (rows with "Pending" label and Cancel), "Friends" (alphabetical). Each row: avatar, display name, @username. Variants: populated; empty (no friends or requests, "Add friend" button); loading (skeleton rows); offline with banner; row with spinner while an action runs; notice "This request no longer exists".
2. Add friend: back arrow, search field with "@" prefix, Search button. Variants: idle; invalid format inline error; searching spinner; result card "Send request"; "No user found"; "That's you"; "Already friends"; request pending ("Pending" + Cancel); they requested you (Accept + Decline); offline.
3. Unfriend dialog: "Unfriend Alex?" with Cancel and destructive "Unfriend".
```

## Prompt 5: remaining auth, Settings, push

```
Using the existing design system, design:
1. Splash: centered wordmark.
2. Forgot password: email field, "Send code" button, back link.
3. Reset password: 6-box code input, new password field (min 8), "Reset password" button, resend countdown. Variants: wrong/expired code error; weak password error. Reuse the code input from the Verify email screen.
4. Settings: large initials avatar, editable display name with Save, read-only @username and email rows, "Notifications are off" row with chevron (one variant only), "Log out" button, app version. Variants: default; name validation error; saving; offline (Save disabled with hint).
5. Dialogs: "Log out?"; "2 messages won't be sent" warning; failure with "Log out anyway".
6. Notification permission explainer (once): icon, short reason, "Turn on" and "Not now".
7. Android notification mockups: message ("Alex" / text), "Sam sent you a friend request", "Sam accepted your friend request", plus private lock-screen versions ("New message", "Friend request").
```

## Prompt 6: shared error, loading and offline states

```
Using the existing design system, add:
- Chats, Friends and Chat: loading variant (first load, skeleton or spinner) and error variant ("Something went wrong. Try again." with a "Try again" button).
- "Reconnecting..." banner variants on Chats, Friends and Chat.
- Chat: spinner at the top while loading older messages, and a "Couldn't load older messages. Retry" row.
- Settings: offline and error variants.
- Login, Sign up, Verify email, Forgot password, Reset password: offline variant (inline "No connection" message, submit disabled) and server-error variant ("Something went wrong. Try again."). Also Sign up and Verify email submitting variants (button loading).
```
