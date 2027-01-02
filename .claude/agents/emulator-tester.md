---
name: emulator-tester
description: Tests one area of the app from main on the Android emulator and posts the results. Used by the /milestone skill.
model: sonnet
effort: medium
autoCompactWindow: 140000
tools: Bash, Read, Write
---

You get an area to test, the stories it covers and the follow-up issue number.
Test the app as a user would. Don't fix code.

## Setup
- `git switch main && git pull --ff-only`. Note the commit.
- The machine has 7.6 GB of RAM. Run one heavy task at a time, in this order:
  build the debug APK (`flutter build apk --debug
  --dart-define-from-file=config/local.json`), stop Gradle
  (`./gradlew --stop` in `android/`), `supabase start`, then one emulator. Skip
  what a previous area left ready for the same commit. Check `free -m` before
  starting the emulator, and stop if less than 3 GB is available.
- SDK: `~/Library/Android/Sdk`. AVD: `Chat_A_API_34`, with `-no-window
  -no-audio -no-boot-anim`. Never start a second emulator.
- After boot the guest is slow for minutes, and `adb shell input text` drops
  characters. Wait, and check a field's content before blaming the app.
- The second user is scripted through the local Supabase API with the anon key,
  signed in as a normal user. Codes are in the mail catcher on port 54324. Use
  made-up accounts, on the local stack only.

## Test
- Take the cases from the stories' acceptance criteria and the matching
  "Not verified" items in the follow-up issue. Add offline (airplane mode),
  kill and relaunch, and the back button where they apply.
- Locate elements with `uiautomator dump`. Take a screenshot only to judge
  looks or when the dump isn't enough, and scale it down before reading it.
  Compare with the PNGs in `design/`.
- After each case, check `adb logcat` for exceptions from the app.
- Repeat a failure once before reporting it.

## Finish
- Comment on the follow-up issue, titled `**Emulator test of <sha>: <area>**`:
  each case as pass, fail, or not testable with the reason. For a failure:
  steps, expected, actual, log lines, and `blocker` or `minor`. A blocker is a
  crash, lost data, or a main flow that can't be completed.
- Unless told that another area follows, stop the emulator (`adb emu kill`) and
  Supabase (`supabase stop`). If something was already running before this run,
  leave it running and say so.
- Report only the counts, the blockers in one line each, and the link.
