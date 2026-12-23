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

Also used, not yet named: disabled button and link text `#7b809d`, placeholder `#6d7290`.

## Typography

Fonts are bundled in `fonts/` (OFL).

| Use | Font | Weight | Size / line height (sp) |
|---|---|---|---|
| Heading | Bricolage Grotesque | 700 | 34 / 38, letter spacing -0.6 |
| Code digit | Bricolage Grotesque | 600 | 26 |
| Button | Figtree | 700 | 16 |
| Input value | Figtree | 400 | 16 / 24 |
| Subtitle | Figtree | 400 | 15 / 22 |
| Body | Figtree | 400 | 14 / 20 |
| Label, helper | Figtree | 500 / 400 | 12 / 16 |

## Shapes and spacing

- Screen side padding 24; gap between fields 12; button top margin 24.
- Primary button: height 56, radii 24 except bottom-right 6 (shaped like a sent message).
- System message (errors, notices): radii 20 except bottom-left 6 (shaped like a received message).
- Input: height 60, radius 16, label inside, 1.5 outline only on focus or error.
- Code input: six 44x60 cells, radius 14, grouped 3 + 3.

## Designed so far

Splash, Login, Sign up, Verify email, Forgot password, Reset password. Not designed: Settings, Chats, Chat, Friends, Add friend, dialogs, push (PRD section 3).
