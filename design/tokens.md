# Design tokens

Source: Figma file `zuvd6BtphgojdO5S15g2qf` (chat-app-agent), page "Page 1", frame
"chat-app — Dark UI system" (node `6:44`). Reference render: `design-system.png`.
Dark theme only (Q35). Target: Android, 360x800 dp portrait, 4/8 grid. Font: Inter.

## Colors (semantic)

| Token | Hex | Use |
|---|---|---|
| background | `#101211` | Screen background |
| surface | `#191d1b` | Cards, rows, their bubbles, dialogs, inputs |
| surface-variant | `#242a26` | Disabled fills, avatar (default), selected nav pill, secondary surfaces |
| border | `#414b44` | Input and secondary-button outlines, dividers |
| text-primary | `#f2f5ef` | Main text |
| text-secondary | `#aab6ad` | Previews, captions, placeholders, inactive nav |
| accent | `#cbf477` | Primary button, own bubbles, active tab, unread badge, links/text buttons |
| on-accent | `#172108` | Text/icons on accent |
| error | `#ff9a96` | Errors, destructive button, offline banner, failed "!" |
| success | `#82d8ac` | Success states |

## Typography (Inter)

| Style | Weight | Size / line height | Letter spacing |
|---|---|---|---|
| Display | 600 | 32 / 40 | 0 |
| Title | 600 | 18 / 24 | 0 |
| Label | 600 | 14 / 20 | 0 |
| Body | 400 | 14 / 20 | 0 |
| Caption | 400 | 12 / 16 | 0 |
| Micro | 600 | 12 / 16 | 0.35 |

## Spacing and radii

- Spacing scale (dp): 4, 8, 12, 16, 20, 24, 32, 40, 48. Only 4/8/12/16 exist as Figma variables.
- Radii (dp): 12 (inputs, buttons, cards), 16 (larger cards, dialogs), 20 (message bubbles), 999 (pills, avatars, badges).

## Components in the sheet

Variants as named in Figma.

| Component | Variants |
|---|---|
| Button | Kind = Primary / Secondary / Text / Destructive; State = Default / Disabled / Loading |
| Text input | State = Default / Focused / Filled / Error (inline message with icon) / Disabled |
| Avatar / Initials | Size = 40 / 48 |
| Bottom nav | Active = Chats / Friends; Friends badge = Off / On |
| List row / Conversation | State = Unread (count badge) / Read |
| Day separator, Unread badge, "99+" badge | |
| Message bubble | Direction = Theirs / Mine; State = Sent / Pending (clock) / Failed (warning + Discard) |
| Connection banner | State = Offline / Reconnecting |
| State block / Retry | Icon, title, message, "Try again" |
| Dialog / Confirmation | Title, text, Cancel (text) + destructive confirm |

## Screens

Frames live on Figma "Page 1" next to the system sheet, 360x800 each. PNGs are 1x.

| Screen | Frames (PNG in `design/auth/`) | Figma node |
|---|---|---|
| Login | `login_default`, `login_invalid-credentials`, `login_submitting` | `9:11`, `9:15`, `9:19` |
| Sign up | `signup_default`, `signup_field-errors`, `signup_email-already-registered` | `9:23`, `9:27`, `9:31` |
| Verify email | `verify-email_default`, `verify-email_wrong-code`, `verify-email_expired-code`, `verify-email_resend-available` | `9:35`, `9:39`, `9:43`, `9:47` |

Patterns introduced by these screens (not yet in the component sheet):
- Header: logo mark (accent rounded square with chat icon) plus "chat-app" wordmark; status bar shown.
- Sign-up flow progress: "STEP 1 OF 2" / "STEP 2 OF 2" label with a two-segment bar (accent = done/current).
- Form error banner: bordered error-color box with icon, bold title, optional hint line or link (used for invalid credentials, email already registered, wrong or expired code).
- Code input: six separate boxes, accent focus ring on the active box, error-colored border when wrong.
- Resend row: "Resend code" disabled with "Resend in 0:45" countdown, becomes an accent text button when available.
- Helper text under inputs (text-secondary, Caption) turns into an inline error (error color, icon).

Notes: the Sign up "field errors" frame shows the username with a capital letter; the app auto-lowercases it (PRD 3.1). Frames not designed yet: Login unverified/offline, Sign up submitting/offline/server error, Verify submitting/offline.

## Known gaps and conflicts with the PRD

- Delivery key in the sheet says bubble time is "24-hour format". PRD 3.3 / Q55 says HH:mm follows the device 12h/24h setting. The PRD wins.
- Not in the component sheet (to be composed from these tokens or designed later): app bars (the auth header above is the only one so far), chat composer, "Seen" label, "New messages" pill, skeleton rows, request rows (Accept/Decline, Pending/Cancel), friend search result card, empty-state variants. (The code input, form error banner and resend row exist only as auth screen patterns above, not as sheet components.)
- Spacing values above 16 are in the sheet text but not defined as Figma variables.
