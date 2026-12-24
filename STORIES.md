# Stories (draft for review)

Step 3 draft: the index. Full bodies are in `stories/`, one file per milestone. After review they are published as GitHub Issues (Q41), then this file and `stories/` are deleted.

`Covers:` in a body cites PRD acceptance criteria as the section prefix plus the position of the checkbox in that section: AU = 3.1, FR = 3.2, MS = 3.3, OF = 3.4, PN = 3.5, RR = 3.6, XC = 4. At publishing, replace each ID with the criterion text, so issues don't depend on this scheme.

Sizing: at most one screen or one server-side capability, about 400 lines of hand-written non-test code, at most 6 acceptance criteria. Work in ID order unless blocked. **U** = needs the user.

## M0 Foundation
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-1 | Flutter scaffold: feature-first folders, minSdk 29, portrait, `allowBackup=false`, local/hosted switch, secret ignores | - | |
| S-2 | CI: analyze, test, 80% line coverage gate excluding generated files | S-1 | |
| S-3 | Local Supabase: `config.toml` (`otp_expiry = 3600`, email confirmation), pgTAP harness, CI job | S-2 | U: Docker, Supabase CLI |
| S-4 | Theme from `tokens.md`, fonts, dark only, shared widgets (button, text field, initials avatar) | S-1 | |
| S-5 | Shared loading, empty and error states; error mapping and log redaction (Q68) | S-4 | |
| S-6 | Drift database, wipe operation, connectivity state (Q59) | S-1 | |

## M1 Auth & profile
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-7 | Server: profiles, username rules, unverified-account replacement, already-registered response, RLS | S-3 | |
| S-8 | Sign up screen | S-5, S-6, S-7 | |
| S-9 | Verify email screen with resend cooldown | S-8 | |
| S-10 | Splash, Login, session routing, unverified login, rejected refresh, two-tab shell | S-9 | |
| S-11 | Forgot password and reset code screens | S-10 | |
| S-12 | Settings: profile view and display-name edit | S-10 | |
| S-13 | Log out, including "Log out anyway" and local wipe | S-12 | |

## M2 Friends
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-14 | Server: friend request and friendship tables, RLS, exact username search | S-7 | |
| S-15 | Server: send (with crossing case), cancel, accept, decline, unfriend functions | S-14 | |
| S-16 | Add friend screen: input rules, search, result variants | S-10, S-14 | |
| S-17 | Friends sync into Drift and Friends tab lists, ordering, states | S-10, S-14 | |
| S-18 | Request actions (send, cancel, accept, decline) in both screens | S-15, S-16, S-17 | |
| S-19 | Unfriend dialog from the Friends row | S-18 | |
| S-20 | Friends live updates: Realtime, catch-up on resume and reconnect, incoming badge, offline banner (Q58) | S-17 | |

## M3 Messaging
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-21 | Server: conversations and messages, send function (friendship, validation, sequence, idempotency), RLS | S-15 | |
| S-22 | Message repository and outbox: queue, send in order, retry vs permanent failure | S-6, S-21 | |
| S-23 | Chat screen: bubbles, pending state, day separators, times, empty state | S-19, S-22 | |
| S-24 | Composer: limits, counter, trim, send | S-23 | |
| S-25 | Failed state, Discard and Copy menu, unsent-count confirmation at log out | S-13, S-24 | |
| S-26 | Message catch-up and Realtime, outbox flush on open and reconnect | S-20, S-24 | |
| S-27 | Chats tab: rows, previews, ordering, states | S-26 | |
| S-28 | History paging: latest ~50 and older pages on scroll-up | S-26 | |
| S-29 | "New messages" pill, auto-scroll rules, tappable URLs | S-26 | |
| S-30 | Read-only chat and Unfriend from the chat app bar | S-26 | |

## M4 Read receipts
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-31 | Server: read pointer function, unread counts, RLS | S-21 | |
| S-32 | Mark-as-read triggers and unread badge | S-27, S-29, S-31 | |
| S-33 | "Seen" label with live and catch-up sync of the other pointer | S-32 | |

## M5 Push
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-34 | Firebase project and app config, kept out of git | S-1 | U: Firebase project, service account key |
| S-35 | Push token table, registration, removal at log out | S-13, S-34 | |
| S-36 | Edge Function and message trigger: payload, truncation, invalid tokens, Deno tests | S-21, S-35 | |
| S-37 | Friend request and accepted triggers | S-15, S-36 | |
| S-38 | Background handler: channels, per-chat replacement, lock-screen version, recipient check | S-36 | |
| S-39 | Notification tap routing and clearing on chat open | S-30, S-37, S-38 | |
| S-40 | Permission explanation screen and Settings "Notifications are off" row | S-12, S-38 | |

## M6 Deploy
| ID | Story | Blocked by | U |
|---|---|---|---|
| S-41 | Hosted Supabase: migrations, function secrets, SMTP, verify `otp_expiry` | S-1 to S-40 | U: project, Gmail app password |
| S-42 | Signed release APK | S-41 | U: signing key |
| S-43 | Real-phone checklist (Q4) | S-42 | U: phone |

## Settled choices
Conversation ID (Q69), read pointer storage (Q70), Edge Function invocation (Q71), local/hosted switch (Q72).

## Publishing the issues
Not done yet. Do this after this file is merged into `main`.

1. Create the labels `area:infra`, `area:auth`, `area:friends`, `area:chat`, `area:push` and `needs-user`.
2. Create one issue per `## S-n:` block in `stories/`, in numeric order, skipping any title that already exists. Title: `S-n: <name>`. Labels: from the `Labels:` line.
3. Body: the rest of the block without the `Labels:` line. Replace the IDs under `Covers:` with the full criterion text from `PRD.md`. Keep `Blocked by:` as story IDs.
4. End each body with: `Standard rules: CLAUDE.md, PRD 4 (cross-cutting), TDD. The PR body includes "Closes #<this issue>".`
5. Check that there are 43 issues, then delete this file and `stories/` in a follow-up PR.
