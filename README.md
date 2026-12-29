# chat-app

A 1:1 chat app in Flutter, Android first. The spec is in `PRD.md`.

## Local backend

Needs Docker and the Supabase CLI. Run these from the repo root.

```sh
supabase start           # first run downloads the images
supabase status -o env   # URLs and keys
supabase stop            # data is kept
```

Copy `config/example.json` to `config/local.json` (untracked) and set
`SUPABASE_ANON_KEY` to the `ANON_KEY` from `supabase status -o env`. Then run the app
on an emulator:

```sh
flutter run --dart-define-from-file=config/local.json
```

The emulator reaches the host's API at `http://10.0.2.2:54321`.

### Reading codes

The local stack sends no real email. Verification and password reset codes
arrive in the mail catcher at <http://127.0.0.1:54324>.

Settings and email templates are in `supabase/`. After changing them, run
`supabase stop` and `supabase start`.

## Push notifications (Firebase)

Both files below are untracked. Neither is needed to run the tests, and a build
without them works with push off.

| File | Where to get it | Used by |
|---|---|---|
| `android/app/google-services.json` | Firebase console: add an Android app with package `com.sundarlucifer.chat_app` | the Android build |
| `config/fcm-service-account.json` | Firebase console: Project settings, Service accounts, Generate new private key | the server only, never the app |

Both come from the same Firebase project. Local and hosted builds share it: the
`--dart-define-from-file` switch does not change the Firebase config.

FCM needs an emulator with a Google Play system image. To check that the app
gets a token, run it, log in and look for `chat_app: pushTokenObtained` in the
log.

## Web (development only)

Android is the target (Q78). The browser build is for quick manual testing
where an emulator is too heavy.

Copy `config/local.json` to `config/web.json` (untracked) and set
`SUPABASE_URL` to `http://127.0.0.1:54321`. With the local stack running:

```sh
flutter run -d web-server --web-port=8080 --dart-define-from-file=config/web.json
```

Open <http://localhost:8080>. This supports hot restart (`R`). To use less
memory, build once and serve the files:

```sh
flutter build web --dart-define-from-file=config/web.json
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Keep the same port: the browser keeps the session and local database per
origin. For a second user, open a private window.

Not testable in a browser: push, notification taps, the system back button,
the on-screen keyboard and app lifecycle behavior.

After upgrading `drift` or `sqlite3`, replace `web/drift_worker.js` and
`web/sqlite3.wasm` with the files from the matching
[drift](https://github.com/simolus3/drift/releases) and
[sqlite3](https://github.com/simolus3/sqlite3.dart/releases) releases.

## Tests

```sh
./tool/check.sh      # format, analyze, Dart tests, coverage gate
supabase test db     # pgTAP tests in supabase/tests, needs the stack running
./tool/functions_test.sh  # Edge Function checks and tests, needs Deno 2.1.4
```

`supabase db reset` rebuilds the local database from the migrations.
